"""Exercise the overnight merge boundary without a daemon or GitHub credentials."""

import runpy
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


if __name__ == "__main__":
    unittest.main()
