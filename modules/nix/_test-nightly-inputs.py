"""Exercise the overnight merge boundary without a daemon or GitHub credentials."""

import os
import runpy
import shutil
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

nightly = runpy.run_path(str(Path(__file__).with_name("_nightly-inputs.py")))
escalate_module = runpy.run_path(str(Path(__file__).with_name("_nightly-escalate.py")))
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

                def fake_run(*args):
                    calls.append(args)
                    if args[:2] == ("git", "branch"):
                        return nightly["BRANCH"]
                    if args[:2] == ("git", "rev-parse"):
                        return SHA
                    return ""

                def fake_api(path, *args):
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
                with patch.dict(
                    nightly["validate"].__globals__,
                    api=fake_api,
                    run=fake_run,
                    drive=lambda: GREEN,
                ), patch.object(
                    shutil, "rmtree", side_effect=OSError("busy")
                ) as rmtree:
                    nightly["validate"]("201", SHA, tree)
                rmtree.assert_called_once_with(tree)
                self.assertTrue(tree.exists())
        finally:
            os.chdir(cwd)

    def test_prune_removes_only_unreferenced_trees(self):
        cwd = os.getcwd()
        try:
            with tempfile.TemporaryDirectory() as td:
                root = Path(td)
                trees = root / "trees"
                state_root = root / "state"
                trees.mkdir()
                keep = trees / f"inputs-201-{SHA}"
                stale = trees / f"inputs-201-{'b' * 40}"
                handed = trees / f"inputs-200-{'c' * 40}"
                unrelated = trees / "inputs-notes"
                for tree in (keep, stale, handed, unrelated):
                    tree.mkdir()
                marker = state_root / "200" / ("c" * 40) / "handed-off"
                marker.parent.mkdir(parents=True)
                marker.touch()
                nightly["prune_trees"](trees, state_root, keep)
                self.assertTrue(keep.exists())
                self.assertFalse(stale.exists())
                self.assertTrue(handed.exists())
                self.assertTrue(unrelated.exists())
        finally:
            os.chdir(cwd)

    def test_marker_exists_before_inbox_and_survives_inbox_failure(self):
        escalate = escalate_module["escalate"]
        seen_at_inbox = []

        def fake_post(path, payload, auth):
            return {"id": "ses_1"}

        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            marker = root / "handed-off"

            def failing_inbox(*args, **kwargs):
                seen_at_inbox.append(marker.exists())
                raise escalate_module["subprocess"].CalledProcessError(1, args)

            with patch.dict(
                os.environ, OPENCODE_SERVER_PASSWORD="pw"
            ), patch.dict(
                escalate.__globals__, post=fake_post
            ), patch.object(
                escalate_module["subprocess"], "run", failing_inbox
            ), self.assertRaises(
                escalate_module["subprocess"].CalledProcessError
            ):
                escalate(str(root), "201", SHA, str(root / "log"), "https://example", marker)
            self.assertEqual(seen_at_inbox, [True])
            self.assertTrue(marker.exists())


if __name__ == "__main__":
    unittest.main()
