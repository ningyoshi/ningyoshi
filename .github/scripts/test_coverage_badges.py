"""Regression tests for the standalone Shields endpoint exporter."""

import unittest
from coverage_badges import endpoint


class EndpointTest(unittest.TestCase):
    def badge(self, covered, total, status):
        return endpoint("function", {"covered": covered, "total": total}, status)

    def test_partial_supported_percentages_are_visible(self):
        for status, color in (("complete", "blue"), ("incomplete", "orange"), ("unknown", "lightgrey")):
            with self.subTest(status=status):
                self.assertEqual(self.badge(574, 796, status), {
                    "schemaVersion": 1,
                    "label": "Function",
                    "message": "72.1%",
                    "color": color,
                })

    def test_never_claim_full_coverage_with_noncomplete_evidence(self):
        for status in ("incomplete", "unknown"):
            with self.subTest(status=status):
                self.assertEqual(self.badge(5, 5, status)["message"], status)
        self.assertEqual(self.badge(5, 5, "complete")["message"], "100%")

    def test_empty_inventory(self):
        for status in ("complete", "incomplete", "unknown"):
            with self.subTest(status=status):
                self.assertEqual(self.badge(0, 0, status)["message"], "n/a")

    def test_truncation(self):
        self.assertEqual(self.badge(9999, 10000, "complete")["message"], "99.9%")

    def test_invalid_evidence(self):
        for covered, total, status in ((2, 1, "complete"), (-1, 1, "unknown"), (0, 1, "invalid"), (True, 1, "complete")):
            with self.subTest(covered=covered, total=total, status=status):
                with self.assertRaises(ValueError):
                    self.badge(covered, total, status)


if __name__ == "__main__":
    unittest.main()
