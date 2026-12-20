import importlib.util
import unittest
from pathlib import Path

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


if __name__ == "__main__":
    unittest.main()
