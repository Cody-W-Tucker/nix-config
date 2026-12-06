import importlib.util
import json
import sys
import tempfile
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location("speech_history", sys.argv.pop(1))
speech_history = importlib.util.module_from_spec(spec)
spec.loader.exec_module(speech_history)

COMMON_WORDS = "their\nthere\nthe\nand\nos\nnix\nhello\nworld\nwindow\nmanager\nuse\n"


class StoreCase(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        root = Path(self.tmp.name)
        self.words = root / "words"
        self.words.write_text(COMMON_WORDS)
        self.vocabulary = root / "vocabulary.json"
        self.vocabulary.write_text("[]")
        self.store = self.open()

    def open(self):
        return speech_history.Store(Path(self.tmp.name) / "state", self.vocabulary, self.words)

    def declare(self, *pairs):
        self.vocabulary.write_text(json.dumps([{"from": s, "to": t} for s, t in pairs]))


class ApplyTest(StoreCase):
    def test_longest_source_wins(self):
        self.declare(("nix", "N"), ("nix os", "NixOS"))
        self.assertEqual(self.store.apply("I use nix os and nix"), "I use NixOS and N")

    def test_longest_source_wins_regardless_of_declaration_order(self):
        self.declare(("nix os", "NixOS"), ("nix", "N"))
        self.assertEqual(self.store.apply("nix os and nix"), "NixOS and N")

    def test_replacement_is_not_rewritten_by_a_later_rule(self):
        self.declare(("foo", "bar"), ("bar", "baz"))
        self.assertEqual(self.store.apply("foo bar"), "bar baz")

    def test_matching_ignores_case_and_whitespace_runs(self):
        self.declare(("nix os", "NixOS"))
        self.assertEqual(self.store.apply("Nix   OS"), "NixOS")

    def test_matches_whole_words_only(self):
        self.declare(("os", "OS"))
        self.assertEqual(self.store.apply("cosmos os"), "cosmos OS")

    def test_empty_text_is_returned_as_is(self):
        self.declare(("os", "OS"))
        self.assertEqual(self.store.apply(""), "")

    def test_newest_learned_rule_replaces_declared_rule_for_the_same_source(self):
        self.declare(("hypoland", "Hyperland"))
        self.store.learn("hypoland", "Hyprland")
        self.assertEqual(self.store.apply("hypoland"), "Hyprland")


class LearnTest(StoreCase):
    def test_edge_punctuation_is_trimmed_so_the_word_is_learned(self):
        result = self.store.learn("I run Hypoland, daily", "I run Hyprland, daily")
        self.assertEqual(result["learned"], [{"from": "Hypoland", "to": "Hyprland"}])
        self.assertEqual(self.store.apply("Hypoland, now"), "Hyprland, now")

    def test_punctuation_only_difference_teaches_nothing(self):
        result = self.store.learn("hello world", "hello, world")
        self.assertEqual(result["learned"], [])
        self.assertEqual(self.store.rules(), [])

    def test_swap_between_common_words_is_a_suggestion_not_a_rule(self):
        result = self.store.learn("use their window", "use there window")
        self.assertEqual(result["learned"], [])
        self.assertEqual(result["pending"], [{"from": "their", "to": "there", "seen": 1}])
        self.assertEqual(self.store.rules(), [])
        self.assertEqual(self.store.apply("their"), "their")
        self.assertEqual(self.store.suggestions(), [{"from": "their", "to": "there", "seen": 1}])

    def test_repeated_common_word_swap_stays_a_suggestion_and_counts(self):
        self.store.learn("their", "there")
        self.store.learn("their", "there")
        self.assertEqual(self.store.rules(), [])
        self.assertEqual(self.store.suggestions(), [{"from": "their", "to": "there", "seen": 2}])

    def test_learned_rule_is_not_listed_as_a_suggestion(self):
        self.store.learn("Hypoland", "Hyprland")
        self.assertEqual(self.store.suggestions(), [])

    def test_one_source_maps_to_one_target_with_the_newest_winning(self):
        self.store.learn("Hypoland", "Hyprland")
        self.store.learn("hypoland", "Hyperland")
        self.assertEqual(self.store.rules(), [{"from": "hypoland", "to": "Hyperland"}])
        self.assertEqual(self.store.apply("Hypoland"), "Hyperland")
        learned = self.store.db.execute("select source, target from candidates where learned is not null").fetchall()
        self.assertEqual(learned, [("hypoland", "Hyperland")])

    def test_correction_longer_than_max_rule_words_is_ignored(self):
        count = 5
        before = " ".join(f"wrongx{i}" for i in range(count))
        after = " ".join(f"rightx{i}" for i in range(count))
        result = self.store.learn(before, after)
        self.assertEqual(result["learned"], [])
        self.assertEqual(result["ignored"], [{"from": before, "to": after}])
        self.assertEqual(self.store.rules(), [])

    def test_correction_at_max_rule_words_is_learned(self):
        count = 4
        before = " ".join(f"wrongx{i}" for i in range(count))
        after = " ".join(f"rightx{i}" for i in range(count))
        result = self.store.learn(before, after)
        self.assertEqual(result["learned"], [{"from": before, "to": after}])

    def test_learned_rules_survive_reopening_the_store(self):
        self.store.learn("Hypoland", "Hyprland")
        self.assertEqual(self.open().apply("Hypoland"), "Hyprland")


if __name__ == "__main__":
    unittest.main()
