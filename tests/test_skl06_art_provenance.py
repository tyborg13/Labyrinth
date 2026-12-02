"""Verify shipped skill art against its provenance and director-approved masters."""
import hashlib
import json
from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]
ICON_DIR = Path("assets/art/icons/skill_tree")
PLATE = Path("assets/art/ui/skill_tree/plate.png")
MASTERS = Path("assets/_masters/skl-06")


def read_json(path):
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def sha256(path):
    return hashlib.sha256((ROOT / path).read_bytes()).hexdigest()


class SkillArtProvenanceTest(unittest.TestCase):
    def test_shipped_art_and_masters_match_recorded_hashes(self):
        skills = read_json("data/skills.json")["skills"]
        expected = {ICON_DIR / f"{skill_id}.png": MASTERS / "icons" / f"{skill_id}.png"
                    for skill_id in skills}
        expected[PLATE] = MASTERS / "plate.png"
        provenance = read_json(ICON_DIR / "provenance.json")
        self.assertEqual(provenance["script"], "tools/skl06/process_art.py")
        self.assertTrue((ROOT / provenance["script"]).is_file())
        self.assertEqual(set(provenance["files"]), {path.as_posix() for path in expected})
        approved = read_json(MASTERS / "provenance.json")["files"]
        self.assertEqual(set(approved), {path.relative_to(MASTERS).as_posix() for path in expected.values()})
        for path, master in expected.items():
            with self.subTest(asset=path):
                record = provenance["files"][path.as_posix()]
                self.assertEqual(record["master"], master.as_posix())
                self.assertEqual(record["sha256"], sha256(path))
                self.assertEqual(record["master_sha256"], sha256(master))
                self.assertEqual(record["master_sha256"], approved[master.relative_to(MASTERS).as_posix()]["sha256"])
                if path == PLATE:
                    left, top, right, bottom = record["crop_box"]
                    self.assertEqual(right - left, bottom - top, "The plate source crop resizes uniformly")
                    cx, cy = record["circle_fit"]["center"]
                    self.assertAlmostEqual((left + right - 1) / 2, cx, delta=0.5)
                    self.assertAlmostEqual((top + bottom - 1) / 2, cy, delta=0.5)


if __name__ == "__main__":
    unittest.main()
