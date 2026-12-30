"""Plan a release on main. Only the separate delivery step receives CF_API_TOKEN."""
import json
import os
import re
import subprocess
import sys

import curseforge
from merge import REPO, REQUIRED


def github(path, data=None):
    args = ["gh", "api", f"repos/{REPO}/{path}"]
    if data is not None:
        args.extend(["--method", "POST", "--input", "-"])
    body = json.dumps(data) if data is not None else None
    return json.loads(subprocess.check_output(args, input=body, text=True))


def report(message):
    print(message, flush=True)
    if "GITHUB_STEP_SUMMARY" in os.environ:
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
            print(message, file=summary, end="\n\n")


def require_current(commit):
    if github("git/ref/heads/main")["object"]["sha"] != commit:
        raise ValueError("A newer commit is on main. Only the current build may publish.")


def verify_merge(commit):
    require_current(commit)
    prs = [
        pr for pr in github(f"commits/{commit}/pulls")
        if pr["merged_at"] and pr["merge_commit_sha"] == commit and pr["base"]["ref"] == "main"
    ]
    if len(prs) != 1:
        raise ValueError("Expected exactly one merged PR for this commit.")
    pr = prs[0]
    head = pr["head"]["sha"]
    merged = github(f"git/commits/{commit}")
    parents = [parent["sha"] for parent in merged["parents"]]
    tested = github(f"git/commits/{head}")
    if parents != [pr["base"]["sha"]] or merged["tree"]["sha"] != tested["tree"]["sha"]:
        raise ValueError("The squash merge must contain exactly the tested PR tree on its original base.")

    for (_, check), workflow in REQUIRED.items():
        runs = github(f"actions/workflows/{workflow}/runs?event=pull_request&head_sha={head}&per_page=1")
        latest = runs["workflow_runs"][0] if runs["workflow_runs"] else None
        if not latest or latest["head_sha"] != head or latest["conclusion"] != "success":
            raise ValueError(f"Missing successful PR run of {workflow} on {head}.")
        jobs = github(f"actions/runs/{latest['id']}/jobs")["jobs"]
        if not any(job["name"] == check and job["conclusion"] == "success" for job in jobs):
            raise ValueError(f"The required {check} job did not pass.")
    report(f"Verified PR #{pr['number']} and its unit and UIForever checks on {head}.")


def last_upload(product):
    # Inactive is an explicit operator decision after checking a lost upload response.
    deployments = github(f"deployments?environment=curseforge-{product}&per_page=100")
    for deployment in deployments:
        number = deployment["id"]
        statuses = github(f"deployments/{number}/statuses?per_page=1")
        if statuses and statuses[0]["state"] == "inactive":
            continue
        if not statuses or statuses[0]["state"] != "success":
            raise ValueError(f"Reconcile deployment {number} in CurseForge before retrying.")
        payload = deployment["payload"]
        if isinstance(payload, str):
            payload = json.loads(payload)
        if not isinstance(payload, dict) or payload.get("product") != product or not payload.get("runtime"):
            raise ValueError(f"Deployment {number} has no matching release receipt.")
        return payload
    if len(deployments) == 100:
        raise ValueError("Could not identify the last accepted upload.")
    return None


def operation_for(env, product):
    if env["GITHUB_EVENT_NAME"] == "push":
        switch = env.get("CF_AUTO_" + product.upper(), "").lower()
        if switch not in ("", "false", "true"):
            raise ValueError("Use true or false for the product's automatic upload switch.")
        return "alpha" if switch == "true" else "disabled"
    manual = ("preview", "preflight", "stage-beta")
    if env["GITHUB_EVENT_NAME"] == "workflow_dispatch" and env["OPERATION"] in manual:
        return env["OPERATION"]
    raise ValueError("Unexpected event or publishing operation.")


def project_id(env, product, operation):
    ids = [env.get("CF_PROJECT_" + key.upper(), "") for key in curseforge.FOLDERS]
    project = env.get("CF_PROJECT_" + product.upper(), "")
    if not re.fullmatch("[1-9][0-9]*", project) or ids.count(project) != 1:
        raise ValueError(f"Set a unique numeric CF_PROJECT_{product.upper()} variable.")
    if operation == "stage-beta" and project != env["CONFIRM_PROJECT"]:
        raise ValueError("Confirm the selected project's numeric ID to stage a Beta.")
    return project


def plan_release(env):
    product, commit = env["PRODUCT"], env["GITHUB_SHA"]
    operation = operation_for(env, product)
    verify_merge(commit)
    package = curseforge.verified_package(product)
    report(f"{product} · {curseforge.archive(product)} · Forever {package['patch']} · ZIP SHA-256 {package['zip']}")
    if operation in ("disabled", "preview"):
        reason = "Automatic uploads are off" if operation == "disabled" else "Preview complete"
        report(f"{reason}. No contact with CurseForge.")
        return None

    project = project_id(env, product, operation)
    previous = last_upload(product)
    if previous and previous.get("project") != project:
        raise ValueError("The project ID differs from the previous upload. Check the listing.")
    if operation == "alpha" and previous is None:
        raise ValueError("Stage the first Beta before switching on automatic Alpha uploads.")
    if operation != "preflight" and previous and previous["runtime"] == package["runtime"]:
        report("This project already received the same runtime files. No upload.")
        return None
    return dict(package, project=project, product=product, operation=operation, commit=commit)


def deliver(plan, token):
    product = plan["product"]
    if curseforge.zip_digest(product) != plan["zip"]:
        raise ValueError("The ZIP changed after verification.")
    version = curseforge.version_id(token, plan["patch"])
    report(f"{product} · Project {plan['project']} · Forever {plan['patch']} · Version ID {version}")
    if plan["operation"] == "preflight":
        report("Preflight complete. Check project ownership in the author dashboard. No upload.")
        return
    if plan["operation"] not in ("alpha", "stage-beta"):
        raise ValueError("Invalid upload operation.")

    require_current(plan["commit"])
    # Reserve before POST. A lost response or a stopped runner leaves an unresolved record.
    deployment = github("deployments", {
        "ref": plan["commit"],
        "auto_merge": False,
        "environment": f"curseforge-{product}",
        "description": f"{product} {plan['operation']}",
        "payload": dict(plan, version=version),
    })
    number = deployment["id"]
    report(f"Reserved GitHub deployment {number}. If this run stops, check CurseForge Files before retrying.")
    file_id = curseforge.upload(token, plan, version)
    report(f"CurseForge accepted file {file_id} for {product} ({plan['operation']}).")
    github(f"deployments/{number}/statuses", {
        "state": "success", "auto_inactive": False, "description": f"CurseForge file {file_id}",
    })


def main():
    if os.environ["GITHUB_REPOSITORY"] != REPO or os.environ["GITHUB_REF"] != "refs/heads/main":
        raise ValueError("Publishing runs only on the original repository's main branch.")
    if sys.argv[1:] == ["plan"]:
        plan = plan_release(os.environ)
        if plan:
            with open(os.environ["GITHUB_OUTPUT"], "a") as output:
                print("plan=" + json.dumps(plan), file=output)
    elif sys.argv[1:] == ["deliver"]:
        deliver(json.loads(os.environ["PLAN"]), os.environ.pop("CF_API_TOKEN", ""))
    else:
        raise ValueError("Expected plan or deliver.")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error))
