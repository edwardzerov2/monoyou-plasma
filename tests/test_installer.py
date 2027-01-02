"""Exercise the release installer against disposable, verified release fixtures."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import shutil
import shlex
import sys
import tempfile
import tarfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class ReleaseInstaller(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.packages = self.root / "packages"
        subprocess.run([sys.executable, str(ROOT / "build.py"), "--package", "--output", str(self.packages)], check=True, capture_output=True)
        self.release = self.root / "release.json"
        self.assets = [
            {"name": p.name, "state": "uploaded", "digest": "sha256:" + hashlib.sha256(p.read_bytes()).hexdigest()}
            for p in self.packages.glob("*.tar.gz")
        ]
        self.release.write_text(json.dumps({"tag_name": "v2.0.0", "draft": False, "prerelease": False, "assets": self.assets}))
        self.manifest = self.root / "SHA256SUMS"
        self.manifest.write_text("".join(a["digest"].split(":")[1] + "  " + a["name"] + "\n" for a in self.assets))
        self.requests = self.root / "requests"
        shutil.copytree(ROOT / "tests/fixtures/konsole", self.root / "konsole")
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        curl = bin_dir / "curl"
        curl.write_text("""#!/usr/bin/env python3
import os,sys,shutil
from pathlib import Path
args=sys.argv[1:]
url=next(x for x in args if x.startswith('https://'))
target=args[args.index('-o')+1]
root=Path(os.environ['FIXTURE_ROOT'])
with (root/'requests').open('a') as f:
    print(url, file=f)
if url.endswith('/latest/download/SHA256SUMS'):
    source=root/'SHA256SUMS'
    status=os.environ.get('MANIFEST_HTTP','200' if source.exists() else '404')
    if '-w' in args:
        print(status,end='')
    if status != '200':
        raise SystemExit(22)
elif url.startswith('https://raw.githubusercontent.com/edwardzerov2/monoyou-themes/'):
    source=root/'konsole'/url.rsplit('/',1)[-1]
elif url.endswith('/releases/latest'):
    source=root/'release.json'
elif '/releases/download/v2.0.0/' in url or '/releases/latest/download/' in url:
    source=root/'packages'/url.rsplit('/',1)[-1]
else:
    raise SystemExit('Unexpected URL: '+url)
shutil.copyfile(source,target)
""")
        curl.chmod(0o755)
        self.env = {**os.environ, "PATH": str(bin_dir) + os.pathsep + os.environ["PATH"],
                    "FIXTURE_ROOT": str(self.root), "XDG_DATA_HOME": str(self.root / "data")}
        self.data = self.root / "data"

    def install(self, *args, check=True):
        return subprocess.run(["bash", str(ROOT / "install.sh"), *args], env=self.env, capture_output=True, text=True, check=check)

    def test_default_install_includes_all_schemes_and_shared_style(self):
        self.install()
        self.assertEqual(len(list((self.data / "color-schemes").glob("*.colors"))), 18)
        self.assertTrue((self.data / "plasma/desktoptheme/monoyou/metadata.json").is_file())
        self.assertNotIn("api.github.com", self.requests.read_text())
        self.assertFalse((self.data / "konsole").exists())

    def test_filtered_schemes_only(self):
        self.install("-t", "Luna", "-c", "Cobalt", "--schemes-only")
        self.assertEqual([p.name for p in (self.data / "color-schemes").iterdir()], ["monoyou-luna-cobalt.colors"])
        self.assertFalse((self.data / "plasma").exists())

    def test_style_only(self):
        self.install("--style-only")
        self.assertTrue((self.data / "plasma/desktoptheme/monoyou/widgets/panel-background.svg").is_file())
        self.assertFalse((self.data / "color-schemes").exists())

    def test_konsole_variants_can_coexist(self):
        args = ("-t", "luna", "-c", "cobalt", "--schemes-only")
        self.install(*args, "--konsole", "monochromatic")
        self.install(*args, "--konsole", "semantic")
        target = self.data / "konsole"
        expected = {"monoyou-luna-cobalt.colorscheme", "monoyou-luna-cobalt-semantic.colorscheme"}
        self.assertEqual({p.name for p in target.iterdir()}, expected)
        for filename in expected:
            self.assertEqual((target / filename).read_bytes(), (self.root / "konsole" / filename).read_bytes())
        self.assertIn("/konsole/monochromatic/monoyou-luna-cobalt.colorscheme", self.requests.read_text())
        self.assertIn("/konsole/semantic/monoyou-luna-cobalt-semantic.colorscheme", self.requests.read_text())
        self.assertFalse((self.data / "plasma").exists())

    def test_konsole_checksum_failure_is_atomic(self):
        (self.root / "konsole" / "monoyou-luna-cobalt-semantic.colorscheme").write_text("corrupt")
        result = self.install("-t", "luna", "-c", "cobalt", "--konsole", "semantic", check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Konsole scheme checksum mismatch", result.stderr)
        self.assertFalse(self.data.exists())

    def test_invalid_konsole_option_rejected_before_download(self):
        result = self.install("--konsole", "invalid", check=False)
        self.assertEqual(result.returncode, 2)
        self.assertFalse(self.requests.exists())
        self.assertFalse(self.data.exists())

    @unittest.skipUnless(shutil.which("script"), "script utility required for interactive test")
    def test_interactive_select_semantic(self):
        command = shlex.join(["bash", str(ROOT / "install.sh"), "-i", "--schemes-only"])
        result = subprocess.run(["script", "-qec", command, "/dev/null"], input="2\n3\n2\n",
                                env=self.env, capture_output=True, text=True, timeout=15)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("Monochromatic", result.stdout)
        self.assertIn("Semantic", result.stdout)
        self.assertTrue((self.data / "konsole" / "monoyou-luna-cobalt-semantic.colorscheme").is_file())
        self.assertEqual(len(list((self.data / "color-schemes").glob("*.colors"))), 1)

    def test_existing_schemes_replaced_without_deleting_unrelated_files(self):
        target = self.data / "color-schemes"
        target.mkdir(parents=True)
        (target / "other.colors").write_text("keep")
        (target / "monoyou-luna-cobalt.colors").write_text("old")
        self.install("-t", "luna", "-c", "cobalt", "--schemes-only")
        self.assertEqual((target / "other.colors").read_text(), "keep")
        self.assertIn("Name=MonoYou Luna Cobalt", (target / "monoyou-luna-cobalt.colors").read_text())

    def test_checksum_failure_does_not_install_partial_release(self):
        path = self.packages / "monoyou-plasma-style.tar.gz"
        path.write_bytes(b"corrupt")
        result = self.install(check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("checksum mismatch", result.stderr)
        self.assertFalse(self.data.exists())

    def test_current_mode_archives_still_install(self):
        self.manifest.unlink()
        for mode in ("helius", "luna"):
            archive = self.packages / f"monoyou-plasma-{mode}.tar.gz"
            with tarfile.open(archive, "w:gz") as old:
                for family in ("amber","amethyst","cobalt","copper","crimson","lagoon","pine","rose","slate"):
                    with tarfile.open(self.packages/f"monoyou-plasma-{family}.tar.gz") as pair:
                        old.addfile(pair.getmember(f"monoyou-{mode}-{family}.colors"),
                                    pair.extractfile(f"monoyou-{mode}-{family}.colors"))
        assets = [{"name": p.name, "state": "uploaded", "digest": "sha256:"+hashlib.sha256(p.read_bytes()).hexdigest()}
                  for p in self.packages.glob("*.tar.gz")
                  if p.name in {"monoyou-plasma-helius.tar.gz","monoyou-plasma-luna.tar.gz","monoyou-plasma-style.tar.gz"}]
        self.release.write_text(json.dumps({"tag_name":"v2.0.0","draft":False,"prerelease":False,"assets":assets}))
        self.install("-c","cobalt")
        self.assertEqual({p.name for p in (self.data/"color-schemes").iterdir()},
                         {"monoyou-helius-cobalt.colors","monoyou-luna-cobalt.colors"})

    def test_incomplete_pairs_refused(self):
        self.manifest.write_text("".join(line+"\n" for line in self.manifest.read_text().splitlines() if not line.endswith("monoyou-plasma-amber.tar.gz")))
        result=self.install(check=False)
        self.assertNotEqual(result.returncode,0)
        self.assertIn("Incomplete paired Plasma release",result.stderr)
        self.assertFalse(self.data.exists())

    def test_legacy_latest_is_rejected_before_installing_anything(self):
        self.manifest.unlink()
        self.release.write_text(json.dumps({"tag_name": "v1.0.0", "draft": False, "prerelease": False, "assets": []}))
        result = self.install(check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("2.x stable release is not available", result.stderr)
        self.assertFalse(self.data.exists())

    def test_duplicate_checksum_refused(self):
        self.manifest.write_text(self.manifest.read_text() + self.manifest.read_text().splitlines()[0] + "\n")
        result=self.install("--style-only", check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Invalid SHA256SUMS", result.stderr)
        self.assertFalse(self.data.exists())

    def test_manifest_permission_error_never_falls_back(self):
        self.env["MANIFEST_HTTP"]="403"
        result=self.install(check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("api.github.com", self.requests.read_text())
        self.assertFalse(self.data.exists())

    def test_missing_download_is_not_partially_installed(self):
        (self.packages/"monoyou-plasma-style.tar.gz").unlink()
        result=self.install("-c","cobalt", check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(self.data.exists())

    def test_missing_manifest_never_accepts_pair_metadata(self):
        self.manifest.unlink()
        result=self.install("-c","cobalt", check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("checksum manifest unavailable",result.stderr)
        self.assertFalse(self.data.exists())


if __name__ == "__main__":
    unittest.main()
