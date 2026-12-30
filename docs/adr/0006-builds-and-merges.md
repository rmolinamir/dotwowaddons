# 0006 · Reproduce builds and require independent checks

Accepted · 2026-12-26 · [Contribution guide](../../CONTRIBUTING.md) · [Toolchain update](https://github.com/rmolinamir/dotwowaddons/pull/5)

## Why

An editor can accept a Lua call that Forever cannot load.
A dependency update can also pass browser tests while breaking the TypeScript compiler.
The Node 26 preset exposed this problem when TypeScript 5.9 rejected its target and library names.

## Decision

- Mise pins executable versions. Check the four Linux and macOS architecture entries in `mise.lock` when updating a tool.
- pnpm pins workspace dependencies and the selected WoW skill release. Keep its version aligned with mise.
- Use StyLua for Lua formatting, Lua 5.1 for parsing and wowlua-ls for Forever diagnostics.
- Use strict TypeScript, Oxlint and Oxfmt for browser code. Built-in rules cover spacing and test structure without another plugin.
- Keep Python for manifest validation, packaging and GitHub checks. Prefer maintained tools when they cover the whole requirement.

```mermaid
flowchart TD
  PR["PR head commit"] --> Unit["unit job"]
  PR --> Matrix["Five Vitest shards"]
  Unit --> ZIP["Tested add-on ZIP"]
  Matrix --> Gate["functional check"]
  Gate --> Guard["Merge helper"]
  Unit --> Guard
  Guard --> Main["Squash onto main"]
  Main --> Rebuild["Repeat fast checks and publish ZIP"]
```

The unit job runs `make -j2 functional-check ci`. [ADR 0015](0015-curseforge-publishing.md) extends this job with a main-branch caller that owns delivery. Each browser job checks the manifest and creates its own ZIP.
This avoids a dependency on the unit job. Each shard publishes separate results, even if another shard fails.
Keep the required check names stable when changing the number of runners.

## Enforcement and limits

Renovate proposes changes. Review the diff, including the runtime, compiler, type declarations and presets together.
Use a topic branch. Run `python3 .github/scripts/merge.py NUMBER --dry-run` before an authorized merge.
The [helper](../../.github/scripts/merge.py) checks both workflows, all reported checks, branch freshness and the exact head commit.

The local hook protects only clones that install it. The helper cannot prevent a direct push from another client.
If the repository plan permits server enforcement, review [the proposed settings](../../.github/main-protection.json) before applying them.
