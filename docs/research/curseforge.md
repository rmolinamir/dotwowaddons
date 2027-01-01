# Publish add-ons to CurseForge

Each merge to main builds two install ZIPs. For each enabled listing the workflow submits the first ZIP as a **Beta**. Later merges submit another Beta only when that add-on's installed files change. See [ADR 0015](../adr/0015-curseforge-publishing.md) for the package checks and [ADR 0016](../adr/0016-automatic-betas.md) for the release policy.

| Listing | Tested ZIP | Project ID variable | ID | Automatic Beta switch |
| --- | --- | --- | --- | --- |
| doteditmode | `doteditmode.zip` | `CF_PROJECT_DOTEDITMODE` | `1921699` | `CF_AUTO_DOTEDITMODE` |
| dottrader | `dottrader.zip` | `CF_PROJECT_DOTTRADER` | `1921693` | `CF_AUTO_DOTTRADER` |

The project name, install folder and TOC basename match. The dottrader project keeps the same CurseForge ID across the [install folder change](../adr/0017-dottrader-installation.md). Link players to the [history transfer instructions](../dottrader/README.md#keep-your-trading-history) when they upgrade.

## Check a submission

Open the [workflow run](https://github.com/rmolinamir/dotwowaddons/actions/workflows/curseforge.yml) for the merge. Find the file ID for each changed add-on in the summary. Check that ID in CurseForge **Files** for the moderation result. CurseForge publishes an approved Beta automatically. Testers can [select the Beta channel](https://support.curseforge.com/support/solutions/articles/9000197242) for updates. Stable releases stay manual.

## Try it without credentials

Open [Build and publish add-ons](https://github.com/rmolinamir/dotwowaddons/actions/workflows/curseforge.yml). Choose **Run workflow**, branch **main**, one listing and **preview**. Check the job summary for the PR, filename, patch and ZIP digest. Download **tested-addons** from the run to install either ZIP. Preview never contacts CurseForge.

## Set up one listing

1. [Create a World of Warcraft project](https://support.curseforge.com/support/solutions/articles/9000197241) with the correct name, description and icon. Select **All Rights Reserved** to match the [repository license](../../LICENSE). Copy its numeric ID. Leave repository packaging webhooks off to prevent duplicate uploads.
2. Set the project ID in [Actions variables](https://github.com/rmolinamir/dotwowaddons/settings/variables/actions). It must match the listing in [curseforge.py](../../.github/scripts/curseforge.py) and differ from the other project's ID.
3. Generate a [CurseForge author token](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) for an account that can upload to the project. Store it in [Actions secrets](https://github.com/rmolinamir/dotwowaddons/settings/secrets/actions) as `CF_API_TOKEN`. Both products use this secret. Keep it out of chat, variables and command arguments.
4. Optionally run **preflight** on main to check the token and resolve the exact Forever patch. Check the displayed project ID against the author dashboard. A version lookup cannot verify permission to upload to that project.
5. Set the listing's automatic switch to `true` before merging. The next verified merge submits the first Beta. Both manual operations are read-only. An unset switch keeps that listing off.

If you uploaded the same files outside Actions, leave the switch off until you have a changed build. The workflow can only compare files with its own upload receipts.

The author token is a repository secret. Restrict who can change workflows. The publishing steps run on main and the build does not inherit the author secret. Review workflow changes before merging. Keep credentials out of public logs, artifacts and issue reports. See [GitHub's guidance](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets).

## Stop or recover an upload

Set the affected switch to `false` to stop future automatic submissions. Check active jobs before assuming an upload stopped. If a token leaked, revoke it in the author dashboard and replace the Actions secret.

- **Missing version**. Check the interface in the shipped TOC and update the verified patch mapping in [curseforge.py](../../.github/scripts/curseforge.py). Interface `16001` maps to `1.60.1`. The upload needs the ID of the matching Forever row.
- **Missing check or newer main**. Check the latest merged PR and both workflows. Run the newest main build after you resolve the issue.
- **GitHub reports HTTP 409 before reservation**. Check that `build / unit` passed on the merged commit. If the build job was renamed, update `required_contexts` in [publish.py](../../.github/scripts/publish.py) to match. GitHub's default [deployment check](https://docs.github.com/en/rest/deployments/deployments#create-a-deployment) also waits for the two publishing jobs that need the reservation to finish.
- **Unresolved deployment**. The summary lists the GitHub deployment number. Check CurseForge **Files**, including files under review, for the product and short commit ID. Do not retry while the outcome is unknown.

Only after you verify the outcome, use GitHub CLI to record it. Replace `DEPLOYMENT_ID` with the affected GitHub deployment number. If CurseForge received the upload, replace `FILE_ID` with its file number and run this command.

~~~sh
gh api --method POST repos/rmolinamir/dotwowaddons/deployments/DEPLOYMENT_ID/statuses \
  -f state=success -F auto_inactive=false -f 'description=CurseForge file FILE_ID'
~~~

If you confirm that CurseForge received no file, mark the reservation inactive. Then rerun the affected job from the latest push to main.

~~~sh
gh api --method POST repos/rmolinamir/dotwowaddons/deployments/DEPLOYMENT_ID/statuses \
  -f state=inactive -F auto_inactive=false -f 'description=Confirmed no upload'
~~~

Moderation can reject a submitted file. Pause automatic uploads, correct the issue and check the new build. For a broken release, restore a known-good version through a reviewed PR.
