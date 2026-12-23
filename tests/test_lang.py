"""Every text of the game has its Valencian, with the same numbers and holes in it (DEC-043)."""
import os
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def test_nothing_is_left_in_english():
    done = subprocess.run([sys.executable, "tools/lang.py"], cwd=ROOT, capture_output=True, text=True)
    assert done.returncode == 0, "run `python3 tools/lang.py update` and fill in what is missing:\n" + done.stdout[-3000:]
