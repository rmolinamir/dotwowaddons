# Publishing dotwowaddons from main

Feasibility study · 2026-12-30 · No publisher is enabled

**Use one CurseForge project per add-on. Send the tested ZIP for each changed add-on from GitHub Actions.** Start with opt-in Alpha builds for testers. Keep public Beta and Release promotion deliberate until the live client checks are routine.

## What a merge would do

~~~mermaid
flowchart LR
    PR[PR checks and review] --> Main[Merge to main]
    Main --> Build[Check add-ons]
    Build --> Files[Same-run tested-addons artifact]
    Files --> Compare{Runtime contents changed?}
    Compare -->|No| Skip[No upload]
    Compare -->|Yes| Verify[Verify project, ZIP and Forever version]
    Verify --> Upload[Upload Alpha to matching project]
    Upload --> Receipt[Record file ID and commit]
    Receipt --> Review[CurseForge review]
    Review --> Testers[Opt-in updates]
~~~

The existing [check workflow](../../.github/workflows/check.yml) tests and packages both products. Its `tested-addons` artifact contains the two install ZIPs. Add a separate job after `unit` only on a successful push to `refs/heads/main`. Restrict publication to a reviewed merge with a successful [UIForever workflow](../../.github/workflows/functional.yml) on the PR head. Verify the PR association and tested tree before publishing. A direct push, missing status or mismatch should stop the upload.

Use [GitHub's same-run artifact download](https://docs.github.com/en/actions/tutorials/store-and-share-data). Select one inner ZIP per upload. Do not send the outer Actions archive or repackage the source tree.

| CurseForge listing | Artifact file | Installed manifest | Proposed GitHub variable |
| --- | --- | --- | --- |
| doteditmode | `doteditmode.zip` | `doteditmode/doteditmode.toc` | `CF_PROJECT_DOTEDITMODE` |
| dottrader | `goldmaker.zip` | `goldmaker/goldmaker.toc` | `CF_PROJECT_DOTTRADER` |

Preserve the second folder name for upgrades and existing SavedVariables. CurseForge documents how [the folder and TOC identify an add-on](https://support.curseforge.com/support/solutions/articles/9000209856-multi-toc-for-world-of-warcraft-addons). The display name can carry the product name and short commit ID while the testing TOCs stay unversioned.

## Which publishing path fits?

| Path | Benefit | Cost in this repository |
| --- | --- | --- |
| [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) | Reuses both tested ZIPs byte for byte. Upload only the changed product. | Supply validated metadata, handle failures and record the response. |
| [BigWigs packager](https://github.com/BigWigsMods/packager) | Established WoW tooling with Forever support and release automation. | Its packaging stage overlaps the existing manifest-based packager. Adopting it needs a comparison of both resulting archives. |
| [CurseForge webhook](https://support.curseforge.com/support/solutions/articles/9000197281) | Can package untagged commits as Alpha and tagged releases by channel. | It packages source again. The monorepo needs separate inclusion rules and cannot directly reuse the ZIP that passed CI. |

## What I checked

- The repository is private. At inspection it had no Actions secrets, variables or deployment environments. No project ID or token was configured in the workflows.
- A local rehearsal compared runtime paths and contents over the commits for this change. The model-only change selected neither add-on. The Edit Mode change selected doteditmode. The trading rename selected dottrader. The combined change selected both. Comparing the same revision selected neither. Both ZIPs matched the runtime tree, with 6 and 74 entries respectively.
- Anonymous reads of `https://wow.curseforge.com/api/game/versions` and `/api/game/wow/versions` both returned HTTP 401. An authenticated version lookup and an actual upload remain untested. No file or secret was sent.
- Both manifests target interface `16001`. [BigWigs' pinned implementation](https://github.com/BigWigsMods/packager/blob/e45e037683fa92761a836be9f35833248e813c16/release.sh#L2726-L2765) queries the WoW endpoint and currently identifies Forever with **game version type** `88568`. Confirm the live result. Match that flavor and `1.60.1` exactly and use the returned row's **id** in `gameVersions`. Neither `16001` nor the type ID is the upload version. Stop if there is no unique match.

## Setup and first delivery

1. Create two [WoW projects](https://support.curseforge.com/support/solutions/articles/9000197241) with distinct numeric IDs. Confirm ownership, licenses, descriptions, icons and redistribution rights. Install each ZIP in a clean client and try an upgrade over the previous trading folder.
2. Submit a first Beta for each project when it is ready. [CurseForge's channel rules](https://support.curseforge.com/support/solutions/articles/9000197242) require an approved Beta or Release for new projects to sync to the app. Alpha users must opt in. Normal users receive Release files by default. [Moderation](https://support.curseforge.com/support/solutions/articles/9000197905-project-statuses-101) can delay availability after an upload succeeds.
3. Store the two IDs as variables. Put the author's upload token in a GitHub secret such as `CF_API_TOKEN`. If the private repository's plan supports [deployment environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments), restrict the secret to a publishing environment and `main`. Otherwise assess who can change workflows before using a repository secret. Keep the token out of PR jobs, ZIPs, command output and URLs.
4. Rehearse both products with the token available only to a read-only version lookup. Print project, commit, channel, file digest and target version. For the first authorized upload, use `isMarkedForManualRelease: true`. Confirm that the correct pending file appears on the correct project.
5. Enable automatic Alpha uploads separately for each project. Use the [documented multipart request](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) with the token in `X-Api-Token`, the binary ZIP in `file` and JSON in `metadata`. Include the verified version ID, `releaseType: "alpha"`, a unique display name and a public changelog. Never publish private PR text automatically.

## Failure and recovery

- Compare a sorted list of entry names and content digests against the last accepted upload per project. ZIP timestamps can change on an identical build. Skip tests, docs and repeats. Track the ZIP digest separately for provenance.
- Serialize uploads [per project](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency). Recheck the last accepted commit before sending a queued build. A delayed older run must never overwrite a newer one.
- Reject missing, duplicated or swapped project IDs. Verify the expected top-level folder and manifest. Never run code from the ZIP with the publishing secret.
- Record the returned file ID, project, channel, content digest and commit. An upload receipt proves submission only. If a response is lost, inspect project files before retrying. A deployment failure for one product must not resend the other.
- Keep a per-product off switch. Stop on authentication errors, version mismatches or moderation rejection. To recover from a broken build, disable uploads and verify a known-good ZIP before publishing the fix.
