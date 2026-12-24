"""Every icon is in the house style (DEC-058): run tools/house_icons.py after drawing one."""
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


class Icons(unittest.TestCase):
    def test_house_style(self):
        done = subprocess.run([sys.executable, str(ROOT / "tools" / "house_icons.py"), "--check"], capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stdout)

    def test_one_file_each(self):
        """An icon is a PNG or an SVG, never both: the SVG would hide the other."""
        icons = ROOT / "assets" / "icons"
        self.assertEqual({p.stem for p in icons.glob("*.png")} & {p.stem for p in icons.glob("*.svg")}, set())


if __name__ == "__main__":
    unittest.main()
