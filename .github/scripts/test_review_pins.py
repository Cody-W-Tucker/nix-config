import importlib.util
import io
import json
import os
import unittest
import urllib.request
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "review_pins", Path(__file__).with_name("review-pins.py")
)
review_pins = importlib.util.module_from_spec(spec)
spec.loader.exec_module(review_pins)


class LangfuseMajorNotice(unittest.TestCase):
    def test_new_major_is_surfaced(self):
        notice = review_pins.major_upgrade_notice("4.98.0", "5.2.1")
        self.assertIsNotNone(notice)
        self.assertIn("Langfuse major upgrade pending", notice)
        self.assertIn("4.98.0", notice)
        self.assertIn("5.2.1", notice)

    def test_same_major_is_not_surfaced(self):
        self.assertIsNone(review_pins.major_upgrade_notice("4.98.0", "4.101.0"))

    def test_latest_release_parses_tag(self):
        latest = review_pins.latest_langfuse_release(
            lambda url: {"tag_name": "v5.2.1"}
        )
        self.assertEqual(latest, "5.2.1")

    def test_latest_release_rejects_unexpected_tag(self):
        with self.assertRaises(ValueError):
            review_pins.latest_langfuse_release(
                lambda url: {"tag_name": "nightly-2026-01-01"}
            )

    def test_unreadable_pin_degrades_to_could_not_check(self):
        with TemporaryDirectory() as directory:
            pinned = Path(directory) / "modules/ai/langfuse/langfuse.nix"
            pinned.parent.mkdir(parents=True)
            pinned.write_text("not a version pin\n")
            previous = Path.cwd()
            self.addCleanup(os.chdir, previous)
            os.chdir(directory)
            notice = review_pins.langfuse_major_notice(
                lambda url: {"tag_name": "v5.2.1"}
            )
        self.assertTrue(notice.startswith("- Could not check"))

    def test_fetch_sends_github_token_when_set(self):
        captured = {}

        class Response(io.BytesIO):
            def __enter__(self):
                return self

            def __exit__(self, *args):
                return False

        def fake_urlopen(request, timeout=None):
            captured["request"] = request
            return Response(json.dumps({"tag_name": "v5.2.1"}).encode())

        with patch.dict(os.environ, {"GH_TOKEN": "test-token"}), patch.object(
            urllib.request, "urlopen", fake_urlopen
        ):
            result = review_pins.fetch_json(
                "https://api.github.com/repos/langfuse/langfuse/releases/latest"
            )
        self.assertEqual(result, {"tag_name": "v5.2.1"})
        self.assertEqual(
            captured["request"].get_header("Authorization"), "Bearer test-token"
        )

    def test_fetch_omits_authorization_without_token(self):
        captured = {}

        class Response(io.BytesIO):
            def __enter__(self):
                return self

            def __exit__(self, *args):
                return False

        def fake_urlopen(request, timeout=None):
            captured["request"] = request
            return Response(b"{}")

        env = {k: v for k, v in os.environ.items() if k != "GH_TOKEN"}
        with patch.dict(os.environ, env, clear=True), patch.object(
            urllib.request, "urlopen", fake_urlopen
        ):
            review_pins.fetch_json(
                "https://api.github.com/repos/langfuse/langfuse/releases/latest"
            )
        self.assertIsNone(captured["request"].get_header("Authorization"))


if __name__ == "__main__":
    unittest.main()
