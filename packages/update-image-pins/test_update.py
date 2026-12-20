import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

from update import refresh


class ImageUpdates(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.path = Path(directory.name) / "langfuse.nix"
        self.path.write_text(
            'langfuseVersion = "4.98.0";\n'
            'image = "example/web:${langfuseVersion}";\n'
            'image = "example/worker:${langfuseVersion}";\n'
            'image = "docker.io/postgres:17";\n'
        )

    @patch("subprocess.check_output", return_value="sha256:" + "a" * 64)
    def test_pair_and_database(self, crane):
        updated = refresh(self.path, 3, "4.101.0")
        self.assertEqual(
            [call.args[0][-1] for call in crane.call_args_list],
            ["example/web:4.101.0", "example/worker:4.101.0", "docker.io/postgres:17"],
        )
        self.assertEqual(updated.count("@sha256:"), 3)
        self.path.write_text(updated)
        for version in ("4.101.0", "4.9.0", "5.0.0"):
            self.assertEqual(refresh(self.path, 3, version), updated)

    @patch("subprocess.check_output", return_value="invalid")
    def test_invalid_registry_response(self, _):
        with self.assertRaisesRegex(ValueError, "Invalid registry digest"):
            refresh(self.path, 3, "4.101.0")


if __name__ == "__main__":
    unittest.main()
