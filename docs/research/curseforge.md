# Publish add-ons to CurseForge

Each merge to main builds two install ZIPs. Automatic uploads start **off**. Enable them separately for each add-on after you check the first Beta. [ADR 0015](../adr/0015-curseforge-publishing.md) explains the design and reference projects.

| Listing | Tested ZIP | Project ID variable | Automatic Alpha switch |
| --- | --- | --- | --- |
| doteditmode | `doteditmode.zip` | `CF_PROJECT_DOTEDITMODE` | `CF_AUTO_DOTEDITMODE` |
| dottrader | `goldmaker.zip` | `CF_PROJECT_DOTTRADER` | `CF_AUTO_DOTTRADER` |

Keep the `goldmaker` install folder so existing installations and sales history carry over. The listing and download name can say dottrader.

## Try it without credentials

Open [Build and publish add-ons](https://github.com/rmolinamir/dotwowaddons/actions/workflows/curseforge.yml). Choose **Run workflow**, branch **main**, one listing and **preview**. Check the job summary for the PR, filename, patch and ZIP digest. Download **tested-addons** from the run to install either ZIP. Preview never contacts CurseForge.

## Set up one listing

1. [Create a World of Warcraft project](https://support.curseforge.com/support/solutions/articles/9000197241) with the correct name, description and icon. Select **All Rights Reserved** to match the [repository license](../../LICENSE). Copy its numeric ID. Leave repository packaging webhooks off to prevent duplicate uploads.
2. Set the corresponding project ID in [Actions variables](https://github.com/rmolinamir/dotwowaddons/settings/variables/actions). Leave the automatic switch unset. The two IDs must differ.
3. Generate a [CurseForge author token](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) for an account that can upload to the project. Store it in [Actions secrets](https://github.com/rmolinamir/dotwowaddons/settings/secrets/actions) as `CF_API_TOKEN`. Both products use this secret. Keep it out of chat, variables and command arguments.
4. Select **preflight** on main. This checks the token and resolves the exact Forever patch. Check the displayed project ID against the author dashboard. A version lookup cannot verify permission to upload to that project.
5. Test the ZIP in Forever. Then select **stage-beta** on main and type the numeric project ID into **confirm_project**. This sends a Beta to CurseForge for review with manual release enabled. Check the returned file ID in **Files**. Release the Beta from the dashboard when ready.
6. After approval and release, set that project's automatic switch to `true`. Future merges upload an Alpha only when this add-on's runtime differs from its last accepted upload. Testers must [opt in to Alphas](https://support.curseforge.com/support/solutions/articles/9000197242). A new project needs an approved Beta or Release to sync to the app. Stable releases stay manual.

If you already uploaded this exact ZIP yourself, wait for a changed build before staging it through Actions. This workflow cannot infer which manually uploaded file matches the repository.

The author token is a repository secret. Restrict who can change workflows. The publishing steps run on main and the build does not inherit the author secret. Review workflow changes before merging. Keep credentials out of public logs, artifacts and issue reports. See [GitHub's guidance](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets).

## Stop or recover an upload

Set the affected switch to `false` to stop future automatic submissions. Check active jobs before assuming an upload stopped. If a token leaked, revoke it in the author dashboard and replace the Actions secret.

- **Missing version**. Check the interface in the shipped TOC and update the verified patch mapping in [curseforge.py](../../.github/scripts/curseforge.py). Interface `16001` maps to `1.60.1`. The upload needs the ID of the matching Forever row.
- **Missing check or newer main**. Check the latest merged PR and both workflows. Run the newest main build after you resolve the issue.
- **Unresolved deployment**. The summary lists the GitHub deployment number. Check CurseForge **Files**, including files under review, for the product and short commit ID. Do not retry while the outcome is unknown.

Only after you verify the outcome, use GitHub CLI to record it. Replace `DEPLOYMENT_ID` with the affected GitHub deployment number. If CurseForge received the upload, replace `FILE_ID` with its file number and run this command.

~~~sh
gh api --method POST repos/rmolinamir/dotwowaddons/deployments/DEPLOYMENT_ID/statuses \
  -f state=success -F auto_inactive=false -f 'description=CurseForge file FILE_ID'
~~~

If you confirm that CurseForge received no file, mark the reservation inactive. Then rerun the affected job on the latest main commit.

~~~sh
gh api --method POST repos/rmolinamir/dotwowaddons/deployments/DEPLOYMENT_ID/statuses \
  -f state=inactive -F auto_inactive=false -f 'description=Confirmed no upload'
~~~

Moderation can reject a submitted file. Pause automatic uploads, correct the issue and check the new build. For a broken release, restore a known-good version through a reviewed PR.
