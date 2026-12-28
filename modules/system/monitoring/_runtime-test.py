import os
import runpy
import subprocess
import sys
import tempfile
from pathlib import Path

source, tool = sys.argv[1:]
runtime = runpy.run_path(source)
old, current, unrelated = [
    Path("/nix/store") / (letter * 32 + "-editor-unwrapped-1.0") for letter in "abc"
]
paths = [pkg / "bin/editor" for pkg in (old, current, unrelated)]
assert list(runtime["stale"]({current}, {old, current}, paths)) == ["editor"]
assert not list(runtime["stale"]({current}, {old, current}, paths[1:]))

with tempfile.TemporaryDirectory() as directory:
    os.environ["SYSTEMD_UNIT_PATH"] = directory
    a, b = Path(directory, "a.target"), Path(directory, "b.target")
    a.write_text("[Unit]\nWants=b.target\nAfter=b.target\n")
    b.write_text("[Unit]\nDescription=B\n")
    command = [tool, "verify", "a.target"]
    subprocess.run(command, check=True, timeout=60)
    b.write_text("[Unit]\nAfter=a.target\n")
    cycle = subprocess.run(
        command, capture_output=True, check=False, text=True, timeout=60
    )
    assert cycle.returncode and "ordering cycle" in cycle.stderr.lower(), cycle.stderr
