"""Check paired release archives without installing any themes."""
import hashlib
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
FAMILIES = ("amber", "amethyst", "cobalt", "copper", "crimson", "lagoon", "pine", "rose", "slate")
MODES = ("helius", "luna")
STYLE = ROOT / "plasma" / "monoyou"


def build(*arguments):
    return subprocess.run([sys.executable, str(ROOT / "build.py"), *map(str, arguments)], capture_output=True, text=True, check=True)


class Packages(unittest.TestCase):
    def test_archives_match_source_builds_and_are_reproducible(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            schemes = root / "schemes"
            archives = root / "archives"
            build("--output", schemes)
            build("--package", "--output", archives)
            names = {f"monoyou-plasma-{family}.tar.gz" for family in FAMILIES} | {"monoyou-plasma-style.tar.gz"}
            self.assertEqual({p.name for p in archives.iterdir()}, names)

            for family in FAMILIES:
                with self.subTest(family=family), tarfile.open(archives / f"monoyou-plasma-{family}.tar.gz", "r:gz") as bundle:
                    expected = {f"monoyou-{mode}-{family}.colors" for mode in MODES}
                    self.assertCountEqual(bundle.getnames(), expected)
                    for member in bundle.getmembers():
                        self.assertTrue(member.isfile())
                        self.assertEqual(bundle.extractfile(member).read(), (schemes / member.name).read_bytes())

            with tarfile.open(archives / "monoyou-plasma-style.tar.gz", "r:gz") as bundle:
                expected = {path.relative_to(STYLE.parent).as_posix() for path in [STYLE, *STYLE.rglob("*")]}
                self.assertCountEqual(bundle.getnames(), expected)
                for member in bundle.getmembers():
                    original = STYLE.parent / member.name
                    if original.is_dir():
                        self.assertTrue(member.isdir())
                    else:
                        self.assertTrue(member.isfile())
                        self.assertEqual(bundle.extractfile(member).read(), original.read_bytes())

            def digests():
                return {path.name: hashlib.sha256(path.read_bytes()).hexdigest() for path in archives.iterdir()}

            before = digests()
            build("--package", "--output", archives)
            self.assertEqual(digests(), before)

    def test_partial_release_packages_are_rejected(self):
        result = subprocess.run(
            [sys.executable, str(ROOT / "build.py"), "--package", "-t", "luna"],
            capture_output=True, text=True,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("--package requires both modes", result.stderr)


if __name__ == "__main__":
    unittest.main()
