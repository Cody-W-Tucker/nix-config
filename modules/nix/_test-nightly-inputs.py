"""Exercise the overnight merge boundary without a daemon or GitHub credentials."""

import os
import runpy
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

nightly = runpy.run_path(str(Path(__file__).with_name("_nightly-inputs.py")))
SHA = "a" * 40
URL = "https://github.com/Cody-W-Tucker/nix-config/pull/201"
GREEN = f"""run:
  head_sha: {SHA}
  pr: "{URL}"
  steps[1]{{step,status,findings,duration_ms}}:
    gate.lint.host-build,completed,0,98341
outcome: checks-passed"""
FAILURE = r"""gate:
  step: gate.lint.host-build
  findings[1]{id,severity,file,action,description}:
    gate.lint.host-build-1,error,"",ask-user,"gate \"host-build\" failed with exit code 1"
"""


class NightlyTest(unittest.TestCase):
    def test_repair_once_then_escalate(self):
        drive = nightly["drive"]
        run = Mock(side_effect=[FAILURE, FAILURE])
        with patch.dict(drive.__globals__, run=run), self.assertRaises(RuntimeError):
            nightly["validated_head"](drive(), URL)
        self.assertEqual(run.call_count, 2)
        self.assertIn("fix", run.call_args.args)
        self.assertIn("gate.lint.host-build-1", run.call_args.args)

    def test_exact_build_and_pr_required(self):
        check = nightly["validated_head"]
        self.assertEqual(check(GREEN, URL), SHA)
        for report in (
            GREEN.replace("completed", "skipped"),
            GREEN.replace(URL, URL + "0"),
            GREEN.replace("checks-passed", "passed"),
            GREEN.replace("completed,0", "completed,1"),
            GREEN + "\n  test_override_reason: exception",
        ):
            with self.subTest(report=report), self.assertRaises(RuntimeError):
                check(report, URL)

    def test_changed_head_cannot_merge(self):
        pr = {
            "state": "open",
            "draft": False,
            "user": {"login": "github-actions[bot]"},
            "head": {
                "repo": {"full_name": nightly["REPO"]},
                "ref": nightly["BRANCH"],
                "sha": "b" * 40,
            },
            "base": {"ref": "main"},
        }
        with self.assertRaises(RuntimeError):
            nightly["verify"](pr, nightly["validated_head"](GREEN, URL))

    def test_merge_watches_checks_and_removes_tree_only_on_merge(self):
        base_pr = {
            "state": "open",
            "draft": False,
            "user": {"login": "github-actions[bot]"},
            "head": {
                "repo": {"full_name": nightly["REPO"]},
                "ref": nightly["BRANCH"],
                "sha": SHA,
            },
            "base": {"ref": "main", "sha": "c" * 40},
            "changed_files": 1,
            "html_url": URL,
        }
        for merged, kept in ((True, False), (False, True)):
            with self.subTest(merged=merged), tempfile.TemporaryDirectory() as td:
                tree = Path(td) / f"inputs-201-{SHA}"
                tree.mkdir()
                calls = []

                def fake_run(*args, calls=calls):
                    calls.append(args)
                    if args[:2] == ("git", "branch"):
                        return nightly["BRANCH"]
                    if args[:2] == ("git", "rev-parse"):
                        return SHA
                    return ""

                def fake_api(path, *args, merged=merged):
                    if path.endswith("/files"):
                        return [{"filename": "flake.lock"}]
                    if args:
                        return {"merged": merged}
                    return base_pr

                cwd = os.getcwd()
                try:
                    with patch.dict(
                        nightly["validate"].__globals__,
                        api=fake_api,
                        run=fake_run,
                        drive=lambda: GREEN,
                    ):
                        if merged:
                            nightly["validate"]("201", SHA, tree)
                        else:
                            with self.assertRaises(RuntimeError):
                                nightly["validate"]("201", SHA, tree)
                finally:
                    os.chdir(cwd)
                checks = [c for c in calls if c[:3] == ("gh", "pr", "checks")]
                self.assertEqual(len(checks), 1)
                self.assertIn("--watch", checks[0])
                self.assertEqual(tree.exists(), kept)

    def test_cleanup_failure_after_merge_does_not_fail_validate(self):
        pr = {
            "state": "open",
            "draft": False,
            "user": {"login": "github-actions[bot]"},
            "head": {
                "repo": {"full_name": nightly["REPO"]},
                "ref": nightly["BRANCH"],
                "sha": SHA,
            },
            "base": {"ref": "main", "sha": "c" * 40},
            "changed_files": 1,
            "html_url": URL,
        }

        def fake_run(*args):
            if args[:2] == ("git", "branch"):
                return nightly["BRANCH"]
            if args[:2] == ("git", "rev-parse"):
                return SHA
            return ""

        def fake_api(path, *args):
            if path.endswith("/files"):
                return [{"filename": "flake.lock"}]
            if args:
                return {"merged": True}
            return pr

        cwd = os.getcwd()
        try:
            with tempfile.TemporaryDirectory() as td:
                tree = Path(td) / f"inputs-201-{SHA}"
                tree.mkdir()
                with (
                    patch.dict(
                        nightly["validate"].__globals__,
                        api=fake_api,
                        run=fake_run,
                        drive=lambda: GREEN,
                    ),
                    patch.object(
                        shutil, "rmtree", side_effect=OSError("busy")
                    ) as rmtree,
                ):
                    nightly["validate"]("201", SHA, tree)
                rmtree.assert_called_once_with(tree)
                self.assertTrue(tree.exists())
        finally:
            os.chdir(cwd)

    def test_main_marks_handed_off_only_after_helper_succeeds(self):
        pr = {
            "state": "open",
            "draft": False,
            "user": {"login": "github-actions[bot]"},
            "number": 201,
            "head": {
                "repo": {"full_name": nightly["REPO"]},
                "ref": nightly["BRANCH"],
                "sha": SHA,
            },
            "base": {"ref": "main"},
        }

        def fail_validate(number, sha, tree):
            raise RuntimeError("validation failed")

        helper_dirs = []
        state = {"fail": True}
        real_run = subprocess.run

        def fake_helper(args, **kwargs):
            if not isinstance(args, list):
                return real_run(args, **kwargs)
            helper_dirs.append(Path(args[2]))
            if state["fail"]:
                raise subprocess.CalledProcessError(1, args)
            return subprocess.CompletedProcess(args, 0)

        def call_main():
            saved = (os.dup(1), os.dup(2))
            try:
                nightly["main"](SHA, "helper.py", "https://example")
            finally:
                os.dup2(saved[0], 1)
                os.dup2(saved[1], 2)
                os.close(saved[0])
                os.close(saved[1])

        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            marker = root / ".local/state/nightly-inputs/201" / SHA / "handed-off"
            scratch = root / ".local/state/nightly-inputs/201" / SHA / "scratch"
            with (
                patch.dict(os.environ, HOME=str(root), OPENCODE_SERVER_PASSWORD="pw"),
                patch.dict(
                    nightly["main"].__globals__,
                    api=lambda path: [pr],
                    validate=fail_validate,
                    run=Mock(return_value=""),
                ),
                patch.object(subprocess, "run", fake_helper),
            ):
                with self.assertRaises(subprocess.CalledProcessError):
                    call_main()
                self.assertFalse(marker.exists())
                state["fail"] = False
                with patch.dict(os.environ, OPENCODE_SERVER_PASSWORD="pw"):
                    call_main()
                self.assertTrue(marker.exists())
            self.assertEqual(helper_dirs, [scratch, scratch])
            self.assertTrue(scratch.is_dir())

    def test_usable_requires_pinned_clone_on_branch(self):
        usable = nightly["usable"]
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            repo = root / "clone"
            repo.mkdir()
            (repo / "file").write_text("x")

            def git(*args):
                return subprocess.run(
                    ("git", "-C", str(repo), *args), check=True, capture_output=True
                )

            git("init", "-b", nightly["BRANCH"])
            git("config", "user.email", "t@t")
            git("config", "user.name", "t")
            git("add", "file")
            git("commit", "-m", "x")
            first = git("rev-parse", "HEAD").stdout.decode().strip()
            (repo / "file").write_text("y")
            git("add", "file")
            git("commit", "-m", "y")
            head = git("rev-parse", "HEAD").stdout.decode().strip()
            self.assertTrue(usable(repo, first))
            self.assertTrue(usable(repo, head))
            self.assertFalse(usable(repo, SHA))
            plain = root / "plain"
            plain.mkdir()
            self.assertFalse(usable(plain, head))
            partial = root / "partial"
            (partial / ".git").mkdir(parents=True)
            self.assertFalse(usable(partial, head))


if __name__ == "__main__":
    unittest.main()
