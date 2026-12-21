"""Inspect user applications, persistent job results and systemd ordering."""

import argparse
import os
import pwd
import re
import subprocess
import sys
import tempfile
from pathlib import Path


def root(path):
    return Path(*path.parts[:4]) if path.parts[:3] == ("/", "nix", "store") else None


def name(path):
    return re.split(r"-[0-9]", path.name[33:], maxsplit=1)[0].removesuffix("-unwrapped")


def closure(paths):
    return set(
        map(
            Path,
            subprocess.check_output(
                ["nix-store", "-qR", *paths], text=True
            ).splitlines(),
        )
    )


def stale(current, previous, executables):
    installed = {name(p) for p in current}
    for path in executables:
        package = root(path)
        if (
            package in previous
            and package not in current
            and name(package) in installed
        ):
            yield name(package)


def processes():
    for exe in Path("/proc").glob("[0-9]*/exe"):
        try:
            if exe.parent.stat().st_uid == os.getuid():
                executable = exe.readlink()
                yield executable
                if executable.name.startswith("electron"):
                    for arg in (exe.parent / "cmdline").read_bytes().split(b"\0")[:3]:
                        if arg.startswith(b"/nix/store/"):
                            yield Path(os.fsdecode(arg))
        except (FileNotFoundError, PermissionError, ProcessLookupError):
            continue


def apps(notify):
    profile = Path("etc/profiles/per-user") / pwd.getpwuid(os.getuid()).pw_name
    current = (Path("/") / profile).resolve(strict=True)
    history = {
        p.resolve()
        for p in Path("/nix/var/nix/profiles").glob(f"system-*-link/{profile}")
        if p.exists()
    } - {current}
    if not history:
        print("No previous user profile available")
        return
    packages = closure([current])
    desktop = {
        name(p)
        for entry in current.glob("share/applications/*.desktop")
        if (p := root(entry.resolve()))
    }
    candidates = set(stale(packages, closure(history), processes())) & desktop
    for app in sorted(candidates):
        print("Restart candidate:", app)
    if notify:
        cache = (
            Path(os.getenv("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}"))
            / "runtime-truth"
        )
        seen = set(cache.read_text().splitlines()) if cache.exists() else set()
        fresh = sorted(app for app in candidates if f"{current}/{app}" not in seen)
        if fresh:
            subprocess.run(
                ["notify-send", "--", "Restart to use the update", ", ".join(fresh)],
                check=True,
            )
        cache.write_text("".join(f"{current}/{app}\n" for app in sorted(candidates)))


def marker(directory, unit, result):
    if not re.fullmatch(r"[\w@.:-]+\.service", unit):
        raise ValueError("expected a simple service name")
    path = directory / unit
    if result == "success":
        path.unlink(missing_ok=True)
    else:
        directory.mkdir(mode=0o700, parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(dir=directory, mode="w", delete=False) as f:
            f.write(result + "\n")
            os.fchmod(f.fileno(), 0o644)
        os.replace(f.name, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "action", choices=["apps", "notify", "failed", "mark", "verify"]
    )
    parser.add_argument("unit", nargs="?")
    args = parser.parse_args()
    state = Path("/var/lib/runtime-truth")
    if args.action in ("apps", "notify"):
        apps(args.action == "notify")
    elif args.action == "mark":
        if not args.unit:
            parser.error("mark needs a service name")
        marker(state, args.unit, os.environ["SERVICE_RESULT"])
    elif args.action == "failed":
        for path in sorted(state.glob("*.service")):
            try:
                print("Last unsuccessful run:", path.name, path.read_text().strip())
            except FileNotFoundError:
                continue
        for path in sorted(
            Path("/var/lib/node-exporter-textfile").glob("nas_backup_*.prom")
        ):
            match = re.search(
                r'^nas_backup_status\{backup="([^"]+)"\} 0$',
                path.read_text(),
                re.MULTILINE,
            )
            if match:
                print("Last unsuccessful backup:", match[1] + ".service")
        subprocess.run(["systemctl", "--failed", "--no-pager"], check=True)
        if os.getenv("XDG_RUNTIME_DIR"):
            subprocess.run(
                ["systemctl", "--user", "--failed", "--no-pager"], check=True
            )
    else:
        result = subprocess.run(
            [
                "systemd-analyze",
                "verify",
                "--man=no",
                "--generators=no",
                "--",
                args.unit or "default.target",
            ],
            check=False,
            env={**os.environ, "LC_ALL": "C", "SYSTEMD_LOG_TARGET": "auto"},
            stderr=subprocess.PIPE,
            text=True,
        )
        sys.stderr.write(result.stderr)
        raise SystemExit(
            result.returncode or int("ordering cycle" in result.stderr.lower())
        )


if __name__ == "__main__":
    main()
