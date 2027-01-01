# 0015 · Publish the tested ZIP for each changed add-on

Accepted · 2026-12-30 · Extends [0001](0001-independent-addons.md) and [0006](0006-builds-and-merges.md)

[ADR 0016](0016-automatic-betas.md) supersedes the first upload and channel policy below. [ADR 0017](0017-dottrader-installation.md) supersedes the separate trading install name. The package checks and recovery rules still apply.

## Why

One merge can change two products, one product or only their tests. The trading project also has a different install name. Repackaging the checkout at release time could ship tests or create a second trading folder. Repeating an upload after a lost response could publish the same build twice.

## Decision

Keep [Check add-ons](../../.github/workflows/check.yml) as the PR unit check. Call the same workflow from [Build and publish add-ons](../../.github/workflows/curseforge.yml) on main. GitHub gives the caller the [artifacts from this run](https://docs.github.com/en/actions/tutorials/store-and-share-data). The build receives no author token. Each product gets a separate publishing job with its own concurrency group.

~~~mermaid
flowchart TD
    PR[PR unit and UIForever pass] --> Merge[Squash to main]
    Merge --> Build[Call Check add-ons]
    Build --> ZIP[Download tested-addons from this run]
    ZIP --> Gate{Same tested tree and expected ZIP?}
    Gate -->|No| Stop[Stop before delivery]
    Gate -->|Yes| Plan{Enabled and runtime changed?}
    Plan -->|No| Done[Keep ZIP in Actions]
    Plan -->|Yes| Lookup[Resolve the Forever version]
    Lookup --> Reserve[Reserve a GitHub deployment]
    Reserve --> Send[Send the original ZIP once]
    Send -->|File ID| Record[Record submission]
    Send -->|Unknown outcome| Hold[Block that product until reconciled]
~~~

The [planner](../../.github/scripts/publish.py) checks the current main commit against its merged PR, base, head tree and successful PR jobs. A squash has a new commit ID, so compare Git trees. A direct push has no matching merged PR. Check each ZIP entry against the existing manifest validator and source bytes.

Use the [WoW author API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) with an exact flavor and patch. A manually confirmed Beta establishes the project ID and first receipt. Each product has a separate switch for automatic Alphas. **Preview** checks the local package. **Preflight** adds a read-only version lookup. Neither submits a file.

Track the sorted paths and content hashes separately from the ZIP hash. A new checkout changes ZIP timestamps. A revert to different runtime files must still publish, so compare with the last accepted upload for this product.

Store the commit, project, channel and digests in a [GitHub deployment](https://docs.github.com/en/rest/deployments/deployments) before submitting. Write the returned file ID to its [status](https://docs.github.com/en/rest/deployments/statuses). This keeps receipts after the build artifact expires. An unfinished deployment blocks retries. A successful submission can still fail moderation.

## References and trade-offs

- [BigWigs](https://github.com/BigWigsMods/BigWigs/blob/45266a23cc57bf40ca75413fcf0367276ac7529d/.github/workflows/build.yml) serializes publishing and checks the repository. [WeakAuras](https://github.com/WeakAuras/WeakAuras2/blob/d2100be83fd9634075f8c80670b8c4be515d3e8b/.github/workflows/build.yml) runs checks and passes credentials to publishing steps. Both use the BigWigs packager.
- Its [Forever lookup](https://github.com/BigWigsMods/packager/blob/e45e037683fa92761a836be9f35833248e813c16/release.sh#L2726-L2765) identifies game version type `88568`. Our [adapter](../../.github/scripts/curseforge.py) stops when it cannot match the exact patch. This can delay an update when CurseForge adds a new game version.
- The packager and [CurseForge webhook](https://support.curseforge.com/support/solutions/articles/9000197281) would package source again. Using the API preserves the ZIP bytes and install folder. We maintain the metadata and recovery rules.
- [TradeSkillMaster distributes on CurseForge](https://www.curseforge.com/wow/addons/tradeskill-master). Its [public repositories](https://github.com/TradeSkillMaster) did not expose the main add-on's upload workflow during this review.

## Verification and rollback

Run `make test-tools` for archive, version, gate and recovery cases. Use the [setup and recovery guide](../research/curseforge.md) for a credential-free preview, the first real submission and recovery. Disable one product without blocking builds or the other product. Restore a known-good runtime through a reviewed revert.
