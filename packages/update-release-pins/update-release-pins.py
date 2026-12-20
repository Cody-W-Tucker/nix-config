import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from pathlib import Path

OBSIDIAN_PINS = Path("modules/apps/_obsidian/releases.json")
CRM_PINS = Path("packages/crm-cli/release.json")
HINDSIGHT_PINS = Path("modules/ai/hindsight/release.json")
CRM_PACKAGE = Path("packages/crm-cli/package.nix")
FAKE_HASH = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
NIX_FLAGS = ["--extra-experimental-features", "nix-command flakes"]
VERSION_RE = re.compile(r"^v?(\d+(?:\.\d+)*)$")
HASH_RE = re.compile(r"^sha256-[A-Za-z0-9+/]{43}=$")
CREDENTIAL_ENV_RE = re.compile(r"(?i)(token|secret|password|credential)")
HINDSIGHT_URL_PREFIX = "https://registry.npmjs.org/@vectorize-io/hindsight-coding-agents/-/"


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def version_key(value):
    match = VERSION_RE.fullmatch(str(value))
    require(match, f"Unsupported release version {value!r}")
    return tuple(int(part) for part in match.group(1).split("."))


def compare_versions(left, right):
    a, b = version_key(left), version_key(right)
    width = max(len(a), len(b))
    a += (0,) * (width - len(a))
    b += (0,) * (width - len(b))
    return (a > b) - (a < b)


def validate_hash(value, label):
    require(isinstance(value, str) and HASH_RE.fullmatch(value), f"{label}: invalid sha256 hash")


def validate_name(value, label):
    require(isinstance(value, str) and value and "/" not in value and value not in (".", ".."), f"{label}: invalid filename")


def validate_plugin(plugin, label):
    require(isinstance(plugin, dict), f"{label}: expected object")
    for field in ("owner", "repo"):
        value = plugin.get(field)
        require(isinstance(value, str) and value and "/" not in value, f"{label}: invalid {field}")
    version_key(plugin.get("version"))


def validate_obsidian(data):
    require(isinstance(data, dict), "obsidian releases: expected object")
    for key in ("linter", "rollover", "git"):
        plugin = data.get(key)
        validate_plugin(plugin, f"obsidian.{key}")
        if key == "linter":
            validate_name(plugin.get("asset"), "obsidian.linter.asset")
            validate_hash(plugin.get("hash"), "obsidian.linter.hash")
        else:
            files = plugin.get("files")
            require(isinstance(files, dict) and files, f"obsidian.{key}.files: expected non-empty object")
            for name, value in files.items():
                validate_name(name, f"obsidian.{key}.files")
                validate_hash(value, f"obsidian.{key}.files.{name}")


def validate_crm(data):
    require(isinstance(data, dict), "crm-cli release: expected object")
    version_key(data.get("version"))
    validate_hash(data.get("srcHash"), "crm-cli.srcHash")
    validate_hash(data.get("bunDepsHash"), "crm-cli.bunDepsHash")


def validate_hindsight(data):
    require(isinstance(data, dict), "hindsight release: expected object")
    version = data.get("version")
    version_key(version)
    url = data.get("url")
    require(url == f"{HINDSIGHT_URL_PREFIX}hindsight-coding-agents-{version}.tgz", "hindsight.url: unexpected npm tarball URL")
    validate_hash(data.get("hash"), "hindsight.hash")


def fetch_json(url):
    request = urllib.request.Request(url, headers={"Accept": "application/json", "User-Agent": "codyos-update-release-pins"})
    if url.startswith("https://api.github.com/") and os.environ.get("GH_TOKEN"):
        request.add_unredirected_header("Authorization", "Bearer " + os.environ["GH_TOKEN"])
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return json.load(response)
    except (urllib.error.URLError, json.JSONDecodeError) as error:
        raise RuntimeError(f"Cannot fetch {url}: {error}") from error


def latest_github_release(repo):
    data = fetch_json(f"https://api.github.com/repos/{repo}/releases/latest")
    require(isinstance(data, dict), f"{repo}: unexpected release response")
    require(not data.get("draft") and not data.get("prerelease"), f"{repo}: latest release is not a published stable release")
    tag = data.get("tag_name")
    require(isinstance(tag, str) and tag, f"{repo}: release has no tag")
    assets = {asset["name"] for asset in data.get("assets", []) if isinstance(asset, dict) and isinstance(asset.get("name"), str)}
    return tag, assets


def latest_npm_package():
    data = fetch_json("https://registry.npmjs.org/@vectorize-io%2fhindsight-coding-agents/latest")
    require(isinstance(data, dict), "hindsight-coding-agents: unexpected npm response")
    version = data.get("version")
    dist = data.get("dist")
    tarball = dist.get("tarball") if isinstance(dist, dict) else None
    require(isinstance(version, str) and isinstance(tarball, str), "hindsight-coding-agents: npm response lacks version or tarball")
    require(tarball == f"{HINDSIGHT_URL_PREFIX}hindsight-coding-agents-{version}.tgz", f"hindsight-coding-agents: unexpected tarball URL {tarball!r}")
    return version, tarball


def nix_environment():
    return {key: value for key, value in os.environ.items() if key != "NIX_CONFIG" and not CREDENTIAL_ENV_RE.search(key)}


def prefetch_hash(url, unpack):
    command = ["nix", *NIX_FLAGS, "store", "prefetch-file", "--json"]
    if unpack:
        command.append("--unpack")
    command.append(url)
    result = subprocess.run(command, check=False, text=True, capture_output=True, env=nix_environment())
    require(result.returncode == 0, f"Cannot prefetch {url}: {result.stderr.strip()}")
    try:
        value = json.loads(result.stdout)["hash"]
    except (json.JSONDecodeError, KeyError) as error:
        raise RuntimeError(f"Cannot read hash for {url}: {error}") from error
    validate_hash(value, url)
    return value


def compute_bun_deps_hash(root, release):
    package = (Path(root) / CRM_PACKAGE).resolve()
    require(package.is_file(), f"missing {package}")
    nixpkgs = os.environ.get("NIXPKGS_PATH")
    require(isinstance(nixpkgs, str) and nixpkgs.startswith("/") and Path(nixpkgs).is_dir(), "NIXPKGS_PATH must point to the nixpkgs source")
    with tempfile.TemporaryDirectory(prefix="update-release-pins-") as temp:
        temp_dir = Path(temp)
        shutil.copyfile(package, temp_dir / "package.nix")
        (temp_dir / "release.json").write_text(json.dumps(release, indent=2) + "\n", encoding="utf-8")
        expression = f"let pkgs = import {json.dumps(nixpkgs)} {{ system = \"x86_64-linux\"; }}; in pkgs.callPackage {json.dumps(str(temp_dir / 'package.nix'))} {{}}"
        result = subprocess.run(
            ["nix", *NIX_FLAGS, "build", "--no-link", "--impure", "--expr", expression],
            check=False,
            text=True,
            capture_output=True,
            env=nix_environment(),
        )
    output = result.stderr + result.stdout
    require(result.returncode != 0, "crm-cli bun dependencies built despite placeholder hash")
    match = re.search(
        r"hash mismatch in fixed-output derivation '[^']*crm-cli-bun-deps[^']*':\n\s*specified: [^\n]+\n\s*got:\s+(sha256-[A-Za-z0-9+/=]+)",
        output,
    )
    require(match, f"Cannot read crm-cli bun dependency hash from nix build:\n{output.strip()}")
    validate_hash(match.group(1), "crm-cli.bunDepsHash")
    return match.group(1)


def pin_status(name, current, latest):
    if compare_versions(current, latest) > 0:
        return f"{name}: {current} (upstream {latest}; keeping installed)"
    return f"{name}: {current} (up to date)"


def update_obsidian(data, releases, prefetch, dry_run):
    messages = []
    linter = data["linter"]
    name, current = "obsidian-linter", linter["version"]
    tag, assets = releases["linter"]
    if compare_versions(tag, current) <= 0:
        messages.append(pin_status(name, current, tag))
    elif dry_run:
        messages.append(f"{name}: would update {current} -> {tag}")
    else:
        require(assets and linter["asset"] in assets, f"{name}: release {tag} lacks {linter['asset']}")
        url = f"https://github.com/{linter['owner']}/{linter['repo']}/releases/download/{tag}/{linter['asset']}"
        linter["version"], linter["hash"] = tag, prefetch(url, True)
        messages.append(f"{name}: {current} -> {tag}")
    for key in ("rollover", "git"):
        plugin = data[key]
        name, current = f"{plugin['owner']}/{plugin['repo']}", plugin["version"]
        tag, assets = releases[key]
        if compare_versions(tag, current) <= 0:
            messages.append(pin_status(name, current, tag))
        elif dry_run:
            messages.append(f"{name}: would update {current} -> {tag}")
        else:
            missing = [file for file in plugin["files"] if file not in assets]
            require(not missing, f"{name}: release {tag} lacks assets {', '.join(missing)}")
            base = f"https://github.com/{plugin['owner']}/{plugin['repo']}/releases/download/{tag}"
            plugin["files"] = {file: prefetch(f"{base}/{file}", False) for file in plugin["files"]}
            plugin["version"] = tag
            messages.append(f"{name}: {current} -> {tag}")
    return messages


def update_hindsight(data, npm_latest, prefetch, dry_run):
    name, current = "hindsight-coding-agents", data["version"]
    latest, tarball = npm_latest
    if compare_versions(latest, current) <= 0:
        return pin_status(name, current, latest)
    if dry_run:
        return f"{name}: would update {current} -> {latest}"
    data.update(version=latest, url=tarball, hash=prefetch(tarball, True))
    return f"{name}: {current} -> {latest}"


def update_crm(root, data, release, prefetch, bun_hash, dry_run):
    tag, _assets = release
    require(tag.startswith("v"), f"crm-cli: unexpected release tag {tag!r}")
    latest, current = tag[1:], data["version"]
    if compare_versions(latest, current) <= 0:
        return pin_status("crm-cli", current, latest)
    if dry_run:
        return f"crm-cli: would update {current} -> {latest}"
    src_hash = prefetch(f"https://github.com/dzhng/crm.cli/archive/refs/tags/v{latest}.tar.gz", True)
    bun_deps_hash = bun_hash(root, {"version": latest, "srcHash": src_hash, "bunDepsHash": FAKE_HASH})
    data.update(version=latest, srcHash=src_hash, bunDepsHash=bun_deps_hash)
    return f"crm-cli: {current} -> {latest}"


def update(root, *, dry_run=False, github=None, npm=None, prefetch=None, bun_hash=None):
    github = github or latest_github_release
    npm = npm or latest_npm_package
    prefetch = prefetch or prefetch_hash
    bun_hash = bun_hash or compute_bun_deps_hash
    root = Path(root).resolve()
    pins = {
        "obsidian": (root / OBSIDIAN_PINS, validate_obsidian),
        "crm": (root / CRM_PINS, validate_crm),
        "hindsight": (root / HINDSIGHT_PINS, validate_hindsight),
    }
    texts, data = {}, {}
    for key, (path, validate) in pins.items():
        require(path.is_file(), f"missing {path}")
        texts[key] = path.read_text(encoding="utf-8")
        data[key] = json.loads(texts[key])
        validate(data[key])
    releases = {key: github(f"{data['obsidian'][key]['owner']}/{data['obsidian'][key]['repo']}") for key in ("linter", "rollover", "git")}
    messages = update_obsidian(data["obsidian"], releases, prefetch, dry_run)
    messages.append(update_hindsight(data["hindsight"], npm(), prefetch, dry_run))
    messages.append(update_crm(root, data["crm"], github("dzhng/crm.cli"), prefetch, bun_hash, dry_run))
    if not dry_run:
        for key, (path, _validate) in pins.items():
            new_text = json.dumps(data[key], indent=2) + "\n"
            if new_text != texts[key]:
                path.write_text(new_text, encoding="utf-8")
    return messages


def main(argv=None):
    parser = argparse.ArgumentParser(prog="update-release-pins", description="Update Obsidian release pins, CRM CLI version and hashes, and Hindsight npm plugin pin.")
    parser.add_argument("--root", type=Path, default=Path.cwd(), help="repository root (default: current directory)")
    parser.add_argument("--dry-run", action="store_true", help="report available updates without writing files or computing hashes")
    args = parser.parse_args(argv)
    try:
        messages = update(args.root, dry_run=args.dry_run)
    except (RuntimeError, OSError, ValueError, KeyError) as error:
        print(f"update-release-pins: {error}", file=sys.stderr)
        return 1
    for message in messages:
        print(message)
    return 0


if __name__ == "__main__":
    sys.exit(main())
