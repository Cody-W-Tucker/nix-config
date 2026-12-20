import base64
import copy
import importlib.util
import json
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest import mock

spec = importlib.util.spec_from_file_location(
    "update_release_pins",
    Path(os.environ.get("UPDATE_RELEASE_PINS_SCRIPT", Path(__file__).with_name("update-release-pins.py"))),
)
updater = importlib.util.module_from_spec(spec)
spec.loader.exec_module(updater)


def sri(value):
    return "sha256-" + base64.b64encode(bytes([value]) * 32).decode()


NPM = "https://registry.npmjs.org/@vectorize-io/hindsight-coding-agents/-/hindsight-coding-agents-"
STUB = '{ pname = "crm-cli"; }\n'
OBSIDIAN = {
    "linter": {"owner": "o", "repo": "linter", "version": "1.0.0", "asset": "l.zip", "hash": sri(10)},
    "rollover": {"owner": "o", "repo": "rollover", "version": "1.0.0", "files": {"main.js": sri(11)}},
    "git": {"owner": "o", "repo": "git", "version": "1.0.0", "files": {"main.js": sri(12), "styles.css": sri(13)}},
}
CRM = {"version": "1.0.0", "srcHash": sri(20), "bunDepsHash": sri(21)}
HINDSIGHT = {"version": "1.0.0", "url": f"{NPM}1.0.0.tgz", "hash": sri(22)}
PINS = (updater.OBSIDIAN_PINS, updater.CRM_PINS, updater.HINDSIGHT_PINS)
RELEASES = {
    "o/linter": ("2.0.0", {"l.zip"}),
    "o/rollover": ("1.0.0", set()),
    "o/git": ("2.0.0", {"main.js", "styles.css"}),
    "dzhng/crm.cli": ("v2.0.0", set()),
}
NPM_NEW = ("2.0.0", f"{NPM}2.0.0.tgz")


class UpdateReleasePinsTest(unittest.TestCase):
    def make_root(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        for rel, data in ((updater.OBSIDIAN_PINS, OBSIDIAN), (updater.CRM_PINS, CRM), (updater.HINDSIGHT_PINS, HINDSIGHT)):
            (root / rel).parent.mkdir(parents=True, exist_ok=True)
            (root / rel).write_text(json.dumps(data, indent=2) + "\n")
        (root / updater.CRM_PACKAGE).write_text(STUB)
        return root

    def snapshot(self, root):
        return {rel: (root / rel).read_bytes() for rel in PINS}

    def data(self, rel):
        return copy.deepcopy({updater.OBSIDIAN_PINS: OBSIDIAN, updater.CRM_PINS: CRM, updater.HINDSIGHT_PINS: HINDSIGHT}[rel])

    def test_updates_all_pins_and_hashes(self):
        root, prefetches, candidate = self.make_root(), [], {}

        def prefetch(url, unpack):
            prefetches.append((url, unpack))
            return sri(len(prefetches))

        def bun_hash(_root, data):
            candidate.update(data)
            return sri(99)

        self.assertEqual(len(updater.update(root, github=RELEASES.__getitem__, npm=lambda: NPM_NEW, prefetch=prefetch, bun_hash=bun_hash)), 5)
        self.assertEqual(
            json.loads((root / updater.OBSIDIAN_PINS).read_text()),
            {
                "linter": {"owner": "o", "repo": "linter", "version": "2.0.0", "asset": "l.zip", "hash": sri(1)},
                "rollover": OBSIDIAN["rollover"],
                "git": {"owner": "o", "repo": "git", "version": "2.0.0", "files": {"main.js": sri(2), "styles.css": sri(3)}},
            },
        )
        self.assertEqual(json.loads((root / updater.HINDSIGHT_PINS).read_text()), {"version": "2.0.0", "url": NPM_NEW[1], "hash": sri(4)})
        self.assertEqual(json.loads((root / updater.CRM_PINS).read_text()), {"version": "2.0.0", "srcHash": sri(5), "bunDepsHash": sri(99)})
        self.assertEqual(candidate, {"version": "2.0.0", "srcHash": sri(5), "bunDepsHash": updater.FAKE_HASH})
        self.assertEqual(
            prefetches,
            [
                ("https://github.com/o/linter/releases/download/2.0.0/l.zip", True),
                ("https://github.com/o/git/releases/download/2.0.0/main.js", False),
                ("https://github.com/o/git/releases/download/2.0.0/styles.css", False),
                (NPM_NEW[1], True),
                ("https://github.com/dzhng/crm.cli/archive/refs/tags/v2.0.0.tar.gz", True),
            ],
        )

    def test_no_updates_does_not_write_or_fetch(self):
        root = self.make_root()
        before = self.snapshot(root)
        current = {
            "o/linter": ("1.0.0", {"l.zip"}),
            "o/rollover": ("1.0.0", {"main.js"}),
            "o/git": ("1.0.0", {"main.js", "styles.css"}),
            "dzhng/crm.cli": ("v1.0.0", set()),
        }
        messages = updater.update(
            root,
            github=current.__getitem__,
            npm=lambda: ("1.0.0", HINDSIGHT["url"]),
            prefetch=lambda *_: self.fail("up-to-date release fetched a hash"),
            bun_hash=lambda *_: self.fail("up-to-date release built dependencies"),
        )
        self.assertIn("obsidian-linter: 1.0.0 (up to date)", messages)
        self.assertIn("crm-cli: 1.0.0 (up to date)", messages)
        self.assertEqual(self.snapshot(root), before)

    def test_dry_run_reports_without_fetching_or_writing(self):
        root = self.make_root()
        before = self.snapshot(root)
        messages = updater.update(
            root,
            dry_run=True,
            github=RELEASES.__getitem__,
            npm=lambda: NPM_NEW,
            prefetch=lambda *_: self.fail("dry run fetched a hash"),
            bun_hash=lambda *_: self.fail("dry run built dependencies"),
        )
        for message in (
            "obsidian-linter: would update 1.0.0 -> 2.0.0",
            "o/git: would update 1.0.0 -> 2.0.0",
            "hindsight-coding-agents: would update 1.0.0 -> 2.0.0",
            "crm-cli: would update 1.0.0 -> 2.0.0",
        ):
            self.assertIn(message, messages)
        self.assertEqual(self.snapshot(root), before)

    def test_newer_installed_version_is_preserved(self):
        root = self.make_root()
        before = self.snapshot(root)
        old = {key: ("v0.5.0", set()) if key == "dzhng/crm.cli" else ("0.5.0", set()) for key in RELEASES}
        messages = updater.update(
            root,
            github=old.__getitem__,
            npm=lambda: ("0.5.0", f"{NPM}0.5.0.tgz"),
            prefetch=lambda *_: self.fail("older release fetched a hash"),
            bun_hash=lambda *_: self.fail("older release built dependencies"),
        )
        self.assertIn("hindsight-coding-agents: 1.0.0 (upstream 0.5.0; keeping installed)", messages)
        self.assertEqual(self.snapshot(root), before)

    def test_missing_asset_fails_without_writing_any_file(self):
        root = self.make_root()
        before = self.snapshot(root)
        releases = dict(RELEASES, **{"o/git": ("2.0.0", {"main.js"})})
        with self.assertRaisesRegex(RuntimeError, "lacks assets styles.css"):
            updater.update(root, github=releases.__getitem__, npm=lambda: ("1.0.0", HINDSIGHT["url"]), prefetch=lambda *_: sri(1), bun_hash=lambda *_: sri(2))
        self.assertEqual(self.snapshot(root), before)

    def test_validation_rejects_bad_versions_hashes_and_filenames(self):
        for mutate in (
            lambda d: d["linter"].__setitem__("hash", "bad"),
            lambda d: d["git"].__setitem__("version", "2.0.0-rc-1"),
            lambda d: d["rollover"]["files"].__setitem__("../escape", sri(1)),
        ):
            data = self.data(updater.OBSIDIAN_PINS)
            mutate(data)
            with self.assertRaises(RuntimeError):
                updater.validate_obsidian(data)
        for rel, key, value, validate in (
            (updater.CRM_PINS, "bunDepsHash", "", updater.validate_crm),
            (updater.HINDSIGHT_PINS, "url", "https://example.invalid/plugin.tgz", updater.validate_hindsight),
        ):
            data = self.data(rel)
            data[key] = value
            with self.assertRaises(RuntimeError):
                validate(data)
        with self.assertRaises(RuntimeError):
            updater.version_key("1.2.3-beta")

    def test_bun_hash_uses_nixpkgs_path_and_adjacent_release_json(self):
        root = self.make_root()
        data = {"version": "2.0.0", "srcHash": sri(6), "bunDepsHash": updater.FAKE_HASH}
        seen = {}

        def fake_run(args, **kwargs):
            expression = args[args.index("--expr") + 1]
            candidate = Path(json.loads(re.search(r'callPackage ("[^"]+")', expression).group(1)))
            seen.update(package=candidate.read_text(), release=json.loads((candidate.parent / "release.json").read_text()), expression=expression, env=kwargs["env"])
            return subprocess.CompletedProcess(
                ["nix"],
                1,
                stdout="",
                stderr=f"error: hash mismatch in fixed-output derivation '/nix/store/x-crm-cli-bun-deps-2.0.0.drv':\n         specified: sha256-AAAA\n            got:    {sri(7)}\n",
            )

        with (
            tempfile.TemporaryDirectory() as nixpkgs,
            mock.patch.dict(os.environ, {"NIXPKGS_PATH": nixpkgs, "GH_TOKEN": "secret", "GITHUB_TOKEN": "secret"}),
            mock.patch.object(updater.subprocess, "run", side_effect=fake_run),
        ):
            self.assertEqual(updater.compute_bun_deps_hash(root, data), sri(7))
        self.assertEqual(seen["package"], STUB)
        self.assertEqual(seen["release"], data)
        self.assertIn(json.dumps(nixpkgs), seen["expression"])
        self.assertNotIn("GH_TOKEN", seen["env"])
        self.assertNotIn("GITHUB_TOKEN", seen["env"])

    def test_bun_hash_rejects_other_hash_mismatch(self):
        root = self.make_root()
        result = subprocess.CompletedProcess(["nix"], 1, stdout="", stderr=f"error: hash mismatch in fixed-output derivation '/nix/store/abc-source.drv':\n         specified: sha256-AAAA\n            got:    {sri(8)}\n")
        with (
            tempfile.TemporaryDirectory() as nixpkgs,
            mock.patch.dict(os.environ, {"NIXPKGS_PATH": nixpkgs}),
            mock.patch.object(updater.subprocess, "run", return_value=result),
            self.assertRaises(RuntimeError),
        ):
            updater.compute_bun_deps_hash(root, {"version": "2.0.0", "srcHash": sri(6), "bunDepsHash": updater.FAKE_HASH})

    def test_prefetch_parses_nix_json_and_rejects_bad_hash(self):
        ok = subprocess.CompletedProcess(["nix"], 0, stdout=json.dumps({"hash": sri(1)}), stderr="")
        with mock.patch.object(updater.subprocess, "run", return_value=ok):
            self.assertEqual(updater.prefetch_hash("https://example", True), sri(1))
        bad = subprocess.CompletedProcess(["nix"], 0, stdout=json.dumps({"hash": "bad"}), stderr="")
        with mock.patch.object(updater.subprocess, "run", return_value=bad), self.assertRaises(RuntimeError):
            updater.prefetch_hash("https://example", False)

    def test_main_returns_failure_on_missing_root(self):
        with tempfile.TemporaryDirectory() as td:
            self.assertEqual(updater.main(["--root", td, "--dry-run"]), 1)


if __name__ == "__main__":
    unittest.main()
