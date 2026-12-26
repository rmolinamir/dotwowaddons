"""Exercise the local push and merge guards without contacting GitHub."""
from pathlib import Path
import subprocess
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from merge import checked_head

UNIT = dict(__typename="CheckRun", name="unit", workflowName="Check add-ons",
            status="COMPLETED", conclusion="SUCCESS")
FUNCTIONAL = dict(UNIT, name="functional", workflowName="Functional tests (UIForever)")
PR = dict(baseRefName="main", state="OPEN", isDraft=False, reviewDecision="",
          mergeStateStatus="CLEAN", headRefOid="abc", statusCheckRollup=[UNIT, FUNCTIONAL])


class BranchPolicy(unittest.TestCase):
    def test_only_complete_green_checks_release_the_head(self):
        self.assertEqual(checked_head(PR), "abc")
        for checks in (
            [], [UNIT], [FUNCTIONAL], [UNIT, dict(FUNCTIONAL, workflowName="Other")],
            [UNIT, dict(FUNCTIONAL, status="QUEUED")], [UNIT, dict(FUNCTIONAL, conclusion="FAILURE")],
            [UNIT, dict(FUNCTIONAL, conclusion="SKIPPED")],
            [UNIT, FUNCTIONAL, {"__typename": "StatusContext", "state": "PENDING"}],
        ):
            with self.subTest(checks=checks), self.assertRaises(ValueError):
                checked_head(dict(PR, statusCheckRollup=checks))

    def test_unready_pr_is_blocked(self):
        for change in (dict(isDraft=True), dict(reviewDecision="CHANGES_REQUESTED"),
                       dict(mergeStateStatus="UNKNOWN"), dict(baseRefName="other"), dict(state="CLOSED")):
            with self.subTest(change=change), self.assertRaises(ValueError):
                checked_head(dict(PR, **change))

    def test_push_checks_every_destination_including_deletions(self):
        topic = "HEAD abc refs/heads/topic def\n"
        for extra, result in [("", 0), ("HEAD abc refs/heads/main def\n", 1),
                              ("(delete) 000 refs/heads/main def\n", 1)]:
            run = subprocess.run([".githooks/pre-push"], input=topic + extra, text=True, capture_output=True)
            self.assertEqual(run.returncode, result)


if __name__ == "__main__":
    unittest.main()
