"""Squash one reviewed pull request only if all checks on its head succeeded."""
import argparse
import json
import subprocess

REPO = "rmolinamir/dotwowaddons"
FIELDS = "baseRefName,headRefOid,isDraft,state,mergeStateStatus,reviewDecision,statusCheckRollup"


def checked_head(pr):
    if pr["baseRefName"] != "main" or pr["state"] != "OPEN" or pr["isDraft"]:
        raise ValueError("Expected an open, ready pull request into main.")
    if pr["mergeStateStatus"] != "CLEAN" or pr["reviewDecision"] in ("CHANGES_REQUESTED", "REVIEW_REQUIRED"):
        raise ValueError("Resolve outstanding reviews, conflicts or checks first.")

    unit_passed = False
    for check in pr["statusCheckRollup"]:
        if check["__typename"] == "CheckRun":
            if check["status"] != "COMPLETED" or check["conclusion"] != "SUCCESS":
                raise ValueError(f"Check has not passed: {check['name']}")
            if check["workflowName"] == "Check add-ons" and check["name"] == "unit":
                unit_passed = True
        elif check["__typename"] != "StatusContext" or check["state"] != "SUCCESS":
            raise ValueError("A commit status is pending, unknown or unsuccessful.")
    if not unit_passed:
        raise ValueError("Missing successful Check add-ons / unit run.")
    return pr["headRefOid"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("number", type=int)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    target = [str(args.number), "--repo", REPO]
    pr = json.loads(subprocess.check_output(["gh", "pr", "view", *target, "--json", FIELDS]))
    try:
        head = checked_head(pr)
    except ValueError as error:
        parser.error(str(error))

    runs = f"repos/{REPO}/actions/workflows/check.yml/runs?event=pull_request&head_sha={head}"
    latest = json.loads(subprocess.check_output(["gh", "api", runs]))["workflow_runs"]
    if not latest or latest[0]["conclusion"] != "success":
        parser.error("Missing successful pull request workflow on the current commit.")

    # GitHub can mark a stale branch CLEAN without strict server-side protection.
    compare = f"repos/{REPO}/compare/main...{head}"
    status = subprocess.check_output(["gh", "api", compare, "--jq", ".status"], text=True)
    if status.strip() != "ahead":
        parser.error("Update the branch from main and rerun checks.")
    print(f"Checks passed for {head}", flush=True)
    if not args.dry_run:
        subprocess.run(["gh", "pr", "merge", *target, "--squash", "--match-head-commit", head], check=True)


if __name__ == "__main__":
    main()
