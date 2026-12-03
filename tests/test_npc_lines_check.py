"""Keep the production NPC dialogue table in the authoring schema."""

import contextlib
import io
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import npc_lines_check


class NpcLinesCheckTest(unittest.TestCase):
    def test_production_table_and_samples(self):
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            self.assertEqual(npc_lines_check.main([]), 0)
        self.assertIn("NPC LINES CHECK: PASS", output.getvalue())


if __name__ == "__main__":
    unittest.main()
