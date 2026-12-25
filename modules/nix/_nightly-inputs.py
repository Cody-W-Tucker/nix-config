"""Update the flake inputs as the NAS user and ship them, never from the live checkout."""

import datetime
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import traceback
from pathlib import Path

REPO = "Cody-W-Tucker/nix-config"
PREFIX = "update/flake-inputs-"
INTENT = (
    "Update the flake inputs and external packages. Resolve compatibility failures for beast and nas, "
    "preserving the intended upgrades and both host builds. Never activate."
)


def run(*args, timeout=300):
    result = subprocess.run(
        args, text=True, stdout=subprocess.PIPE, check=False, timeout=timeout
    )
    print(result.stdout, flush=True)
    result.check_returncode()
    return result.stdout.strip()


def api(path, *args):
    return json.loads(run("gh", "api", f"repos/{REPO}/pulls{path}", *args))


def verify(pr, branch, sha):
    if not (
        pr["state"] == "open"
        and not pr["draft"]
        and (pr["head"]["repo"] or {}).get("full_name") == REPO
        and pr["head"]["ref"] == branch
        and pr["head"]["sha"] == sha
        and pr["base"]["ref"] == "main"
    ):
        raise RuntimeError("Update PR changed or is not eligible")


def validated_head(report, url):
    lines = report.splitlines()
    heads = re.findall(r'^  head_sha: "?([0-9a-f]{40})"?$', report, re.MULTILINE)
    if not (
        len(heads) == 1
        and "outcome: checks-passed" in lines
        and f'  pr: "{url}"' in lines
        and re.search(r"^    gate\.lint\.host-build,completed,0,", report, re.MULTILINE)
        and "automatic_skips" not in report
        and "override_reason:" not in report
    ):
        raise RuntimeError("No complete No Mistakes build and CI proof")
    return heads[0]


def gate_findings(report):
    header = re.search(
        r"^gate:\n(?:.*\n)*?  findings\[\d+\]\{id,severity,file,action,description\}:\n",
        report,
        re.MULTILINE,
    )
    if not header:
        return []
    ids = []
    for line in report[header.end() :].splitlines():
        if not line.startswith("    "):
            break
        ids.append(line.strip().split(",", 1)[0].strip('"'))
    return ids


def warm():
    """Fetch and build every host and check before No Mistakes, so its host-build
    gate and any fix round rebuild only what changed. Failures are left for the gate."""
    try:
        status = subprocess.run(
            ["nix", "run", ".#host-build"], check=False, timeout=2 * 3600
        ).returncode
        print(f"Warm build finished with exit code {status}", flush=True)
    except subprocess.TimeoutExpired:
        print("Warm build timed out; No Mistakes continues from the partial store", flush=True)


def drive():
    axi = ("no-mistakes", "axi")
    report = run(*axi, "run", "--wait", "3h", "--intent", INTENT, timeout=4 * 3600)
    seen = set()
    while not re.search(r"^outcome: ", report, re.MULTILINE):
        gate = re.search(r"^gate:\n  step: (\S+)\n", report, re.MULTILINE)
        if not gate:
            break
        step = gate.group(1)
        if step == "gate.lint.host-build":
            host_build_finding = re.search(
                r"^  findings\[1\]\{id,severity,file,action,description\}:\n"
                r'    "?(gate\.lint\.host-build-\d+)"?,error,.*?,ask-user,.*failed with exit code ',
                report,
                re.MULTILINE,
            )
            if not host_build_finding:
                break
            findings = [host_build_finding[1]]
        elif step == "lint":
            findings = gate_findings(report)
            if not findings:
                break
        else:
            break
        key = (step, tuple(findings))
        if key in seen:
            break
        seen.add(key)
        report = run(
            *axi,
            "respond",
            "--step",
            step,
            "--action",
            "fix",
            "--findings",
            ",".join(findings),
            "--wait",
            "2h",
            timeout=3 * 3600,
        )
    return report


def remove_tree(tree):
    os.chdir(tree.parent)
    shutil.rmtree(tree)


def usable(tree, branch):
    if not (tree / ".git").exists():
        return False
    try:
        return run("git", "-C", str(tree), "branch", "--show-current") == branch
    except subprocess.SubprocessError:
        return False


def escalate(tree, branch, stamp, state, helper, web, password):
    signal.signal(signal.SIGTERM, signal.SIG_IGN)
    scratch = state / "scratch"
    scratch.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            sys.executable,
            helper,
            tree if usable(tree, branch) else scratch,
            branch,
            stamp,
            state / "pipeline.log",
            web,
        ],
        env=dict(os.environ, OPENCODE_SERVER_PASSWORD=password),
        check=True,
        timeout=300,
    )
    (state / "handed-off").touch()


def pending():
    return [
        pr
        for pr in api("?state=open&base=main&per_page=100")
        if pr["head"]["ref"].startswith(PREFIX)
        and (pr["head"]["repo"] or {}).get("full_name") == REPO
    ]


def update(branch, tree):
    if tree.exists():
        raise RuntimeError("Preserving an earlier update worktree")
    run(
        "git",
        "clone",
        "--branch",
        "main",
        f"https://github.com/{REPO}.git",
        tree,
        timeout=3600,
    )
    os.chdir(tree)
    run("git", "switch", "--create", branch)
    run("nix", "flake", "update", timeout=3600)
    run("nix", "run", ".#update-external-packages", timeout=7200)
    if not run("git", "status", "--porcelain"):
        print("Inputs and external packages are already current", flush=True)
        remove_tree(tree)
        return False
    run(
        "git",
        "commit",
        "--message",
        "chore(flake): update inputs and external packages",
        "--",
        "flake.lock",
        "packages",
    )
    if run("git", "status", "--porcelain"):
        raise RuntimeError("Update changed files outside flake.lock and packages")
    run(
        "git",
        "config",
        "credential.https://github.com.helper",
        "!gh auth git-credential",
    )
    warm()
    run("no-mistakes", "init", "--skip-user-skill")
    report = drive()
    pulls = api(f"?state=open&head=Cody-W-Tucker:{branch}&base=main")
    if len(pulls) != 1:
        raise RuntimeError("No Mistakes did not open one update PR")
    number = str(pulls[0]["number"])
    head = validated_head(report, pulls[0]["html_url"])
    current = api(f"/{number}")
    verify(current, branch, head)
    run("git", "fetch", "origin", "main", branch, timeout=3600)
    run("git", "merge-base", "--is-ancestor", current["base"]["sha"], head)
    run(
        "gh",
        "pr",
        "checks",
        number,
        "--required",
        "--watch",
        "--repo",
        REPO,
        timeout=7200,
    )
    merged = api(
        f"/{number}/merge",
        "--method",
        "PUT",
        "-f",
        f"sha={head}",
        "-f",
        "merge_method=squash",
    )
    if not merged["merged"]:
        raise RuntimeError("GitHub declined merge")
    remove_tree(tree)
    return number


def _stopped_by_systemd(signum, frame):
    raise RuntimeError("nightly-inputs stopped by systemd (RuntimeMaxSec)")


def main(helper, web):
    signal.signal(signal.SIGTERM, _stopped_by_systemd)
    password = os.environ.pop("OPENCODE_SERVER_PASSWORD")
    stamp = datetime.date.today().strftime("%Y%m%d")
    branch = f"{PREFIX}{stamp}"
    state = Path.home() / ".local/state/nightly-inputs" / stamp
    state.mkdir(parents=True, exist_ok=True)
    if (state / "handed-off").exists():
        return
    open_pulls = pending()
    if open_pulls:
        unrecognised = []
        for pr in open_pulls:
            old_branch = pr["head"]["ref"]
            old_stamp = old_branch[len(PREFIX) :]
            if not re.fullmatch(r"[0-9]{8}", old_stamp):
                unrecognised.append(f"#{pr['number']} ({old_branch})")
                continue
            old_state = Path.home() / ".local/state/nightly-inputs" / old_stamp
            if (old_state / "handed-off").exists():
                print(f"Update PR #{pr['number']} is still open; skipping", flush=True)
                continue
            old_state.mkdir(parents=True, exist_ok=True)
            old_tree = Path.home() / "worktrees/codyos" / f"inputs-{old_stamp}"
            print(
                f"Update PR #{pr['number']} is open without a repair hand-off; escalating",
                flush=True,
            )
            escalate(old_tree, old_branch, old_stamp, old_state, helper, web, password)
        if unrecognised:
            raise RuntimeError(
                "Open update PR(s) with unrecognised branch: " + ", ".join(unrecognised)
            )
        return
    tree = Path.home() / "worktrees/codyos" / f"inputs-{stamp}"
    tree.parent.mkdir(parents=True, exist_ok=True)
    log = state / "pipeline.log"
    with log.open("a") as output:
        os.dup2(output.fileno(), 1)
        os.dup2(output.fileno(), 2)
        try:
            number = update(branch, tree)
        except (
            RuntimeError,
            OSError,
            ValueError,
            LookupError,
            subprocess.SubprocessError,
        ):
            traceback.print_exc()
            escalate(tree, branch, stamp, state, helper, web, password)
            return
    signal.signal(signal.SIGTERM, signal.SIG_IGN)
    if number:
        run(
            "inbox",
            f"Flake update #{number} passed No Mistakes and merged. The nightly build and NAS switch now follow main.",
        )


if __name__ == "__main__":
    try:
        main(*sys.argv[1:])
    except Exception:
        subprocess.run(
            [
                "inbox",
                "Nightly flake automation failed. Check nightly-inputs and ~/.local/state/nightly-inputs.",
            ],
            check=False,
            timeout=60,
        )
        raise
