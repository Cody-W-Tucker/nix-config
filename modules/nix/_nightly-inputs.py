"""Drive the bot's flake PR as the NAS user, never from the live checkout."""

import json
import os
import re
import shutil
import subprocess
import sys
import traceback
from pathlib import Path

REPO = "Cody-W-Tucker/nix-config"
BRANCH = "update/flake-lock"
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


def verify(pr, sha):
    if not (
        pr["state"] == "open"
        and not pr["draft"]
        and pr["user"]["login"] == "github-actions[bot]"
        and pr["head"]["repo"]["full_name"] == REPO
        and pr["head"]["ref"] == BRANCH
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


def drive():
    axi = ("no-mistakes", "axi")
    report = run(*axi, "run", "--wait", "3h", "--intent", INTENT, timeout=4 * 3600)
    host_build_finding = re.search(
        r"^  findings\[1\]\{id,severity,file,action,description\}:\n"
        r'    "?(gate\.lint\.host-build-\d+)"?,error,.*?,ask-user,.*failed with exit code ',
        report,
        re.MULTILINE,
    )
    if host_build_finding and "gate:\n  step: gate.lint.host-build\n" in report:
        report = run(
            *axi,
            "respond",
            "--step",
            "gate.lint.host-build",
            "--action",
            "fix",
            "--findings",
            host_build_finding[1],
            "--wait",
            "2h",
            timeout=3 * 3600,
        )
    return report


def remove_tree(tree):
    os.chdir(tree.parent)
    shutil.rmtree(tree)


def usable(tree, sha):
    if not (tree / ".git").exists():
        return False
    try:
        if run("git", "-C", str(tree), "branch", "--show-current") != BRANCH:
            return False
        run("git", "-C", str(tree), "merge-base", "--is-ancestor", sha, "HEAD")
        return True
    except subprocess.SubprocessError:
        return False


def validate(number, sha, tree):
    pr = api(f"/{number}")
    verify(pr, sha)
    if (
        pr["changed_files"] != 1
        or api(f"/{number}/files")[0]["filename"] != "flake.lock"
    ):
        raise RuntimeError("Initial bot update must only change flake.lock")

    if not tree.exists():
        run(
            "git",
            "clone",
            "--branch",
            BRANCH,
            f"https://github.com/{REPO}.git",
            tree,
            timeout=3600,
        )
    os.chdir(tree)
    if (
        run("git", "branch", "--show-current") != BRANCH
        or run("git", "rev-parse", "HEAD") != sha
        or run("git", "status", "--porcelain")
    ):
        raise RuntimeError("Preserving unexpected local changes")
    run("nix", "run", ".#update-external-packages", timeout=7200)
    if run("git", "status", "--porcelain"):
        run("git", "commit", "--message", "Update external packages", "--", "packages")
    run(
        "git",
        "config",
        "credential.https://github.com.helper",
        "!gh auth git-credential",
    )
    run("no-mistakes", "init", "--skip-user-skill")
    head = validated_head(drive(), pr["html_url"])
    current = api(f"/{number}")
    verify(current, head)
    run("git", "fetch", "origin", "main", BRANCH, timeout=3600)
    run("git", "merge-base", "--is-ancestor", current["base"]["sha"], head)
    run(
        "gh",
        "pr",
        "checks",
        str(number),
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


def main(sha, helper, web):
    password = os.environ.pop("OPENCODE_SERVER_PASSWORD")
    pulls = api(f"?state=open&head=Cody-W-Tucker:{BRANCH}&base=main")
    if not pulls or pulls[0]["head"]["sha"] != sha:
        return
    verify(pulls[0], sha)
    number = str(pulls[0]["number"])
    state = Path.home() / ".local/state/nightly-inputs" / number / sha
    state.mkdir(parents=True, exist_ok=True)
    tree = Path.home() / "worktrees/codyos" / f"inputs-{number}-{sha}"
    tree.parent.mkdir(parents=True, exist_ok=True)
    log = state / "pipeline.log"
    if (state / "handed-off").exists():
        return
    with log.open("a") as output:
        os.dup2(output.fileno(), 1)
        os.dup2(output.fileno(), 2)
        try:
            validate(number, sha, tree)
        except (
            RuntimeError,
            OSError,
            ValueError,
            LookupError,
            subprocess.SubprocessError,
        ):
            traceback.print_exc()
            scratch = state / "scratch"
            scratch.mkdir(parents=True, exist_ok=True)
            subprocess.run(
                [
                    sys.executable,
                    helper,
                    tree if usable(tree, sha) else scratch,
                    number,
                    sha,
                    log,
                    web,
                ],
                env=dict(os.environ, OPENCODE_SERVER_PASSWORD=password),
                check=True,
                timeout=300,
            )
            (state / "handed-off").touch()
            return
    run(
        "inbox",
        f"Flake update #{number} passed No Mistakes and merged. The nightly NAS build will now check main.",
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
