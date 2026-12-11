import tempfile
import unittest
from pathlib import Path
from release_integrity import create, verify, REQUIRED, MANIFEST


class ReleaseTests(unittest.TestCase):
    def test_exact_release_and_wrong_asset_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name in REQUIRED:
                (root / name).write_text(name)
            revision = "a" * 40
            digest = create(root, revision)
            fetch = lambda name: (root / name).read_bytes()
            verify(fetch, revision, digest)
            with self.assertRaises(ValueError):
                verify(fetch, "b" * 40, digest)
            (root / REQUIRED[0]).write_text("wrong")
            with self.assertRaises(ValueError):
                verify(fetch, revision, digest)
            (root / MANIFEST).write_text("{}")
            with self.assertRaises(ValueError):
                verify(fetch, revision, digest)

    def test_missing_asset_fails(self):
        with tempfile.TemporaryDirectory() as temp:
            with self.assertRaises(ValueError):
                create(Path(temp), "a" * 40)
