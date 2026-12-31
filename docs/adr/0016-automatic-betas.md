# 0016 · Publish automatic Betas from the first upload

Accepted · 2026-12-31 · Supersedes the release policy in [0015](0015-curseforge-publishing.md)

## Why

Testers should get the first build and later fixes on the same channel. A manual first release delays testing. Moving updates to Alpha would make testers change their app settings again.

## Decision

Use the [same checks](0015-curseforge-publishing.md) for every merge. Before the first upload there is no receipt to check the destination against. Store each project's ID beside its install folder in the [adapter](../../.github/scripts/curseforge.py). Check that the configured ID matches that listing and belongs to only one add-on.

~~~mermaid
flowchart TD
    Start[Verified main build] --> Enabled{Publishing enabled for this add-on?}
    Enabled -->|No| Skip[Keep the ZIP in Actions]
    Enabled -->|Yes| Check{Last submission for this project}
    Check -->|Unresolved| Hold[Check CurseForge Files]
    Check -->|Same installed files| Skip
    Check -->|First upload or changed files| Beta[Submit a Beta without a manual hold]
    Beta --> Receipt[Record the file ID]
    Receipt -->|CurseForge approves| Available[Beta available to testers]
~~~

Only a push to `main` can submit a file. Manual runs can preview the ZIP or check the token and game version. Keep stable releases outside this workflow.

## Consequences

Each enabled add-on can reach testers as soon as CurseForge approves its file. Review runtime changes before merging. A documentation change alone skips an add-on whose installed files already match its last receipt. Pause either listing with its own switch. Follow the [recovery guide](../research/curseforge.md) if a submission has no receipt.
