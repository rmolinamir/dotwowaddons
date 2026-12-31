# Contributing to dotwowaddons

Start with the [setup instructions](README.md#develop) and [project conventions](AGENTS.md). The same review expectations apply to human and agent-assisted changes.

## Protect main

Run `make guard-main` once per clone. This installs a local pre-push hook that rejects updates and deletions of `main` across worktrees. It preserves existing hooks. A local hook cannot prevent pushes from another clone or edits on GitHub.

Push a topic branch and open a pull request into `main`. Review the diff and resolve comments. Check the current PR with `python3 .github/scripts/merge.py NUMBER --dry-run`. Omit `--dry-run` to squash and merge an authorized PR. The helper requires GitHub CLI, an up-to-date branch, successful pull request runs of `check.yml` and `functional.yml` and green reported checks. It pins the head commit so a later push invalidates the merge. Only GitHub branch protection can enforce these rules across clients and prevent races with other merges.

The [branch protection policy](.github/main-protection.json) requires a PR, the GitHub Actions unit and functional checks, an up-to-date branch and resolved conversations. It permits the owner to merge without a second reviewer. Compare the live settings with the policy before replacing any existing rules.

## License

The [license](LICENSE) permits personal modifications and changes submitted to this project. Keep third-party terms intact and check that you have permission to contribute any code, data or artwork you include.

## Pick one player problem

Search existing issues first. For a bug, include a small reproduction. For a feature, describe the player's decision, data available at that point and expected result. Discuss changes to saved data, public commands or shared tooling early.

## Make the change easy to review

Keep one independently testable change per pull request. If a change spans several layers, explain which behavior to follow first. For example, a pricing change can start with a failing fixture, then the calculation, then how the panel displays it. Explain new dependencies and the behavior when they are missing.

## Keep code readable

Use the names players see for actions and the units the API expects for values. Use names such as `unitPrice`, `quantity` and `totalCopper` when two prices could be confused. Give each function one job. Use early returns for missing data and name checks that combine several conditions. Explain why an unusual check exists, especially for delayed events or stale prices.

Keep rules in plain Lua. Pass the functions that talk to WoW or another add-on into the application at startup. These functions form a port. A production adapter calls the real API. A test adapter returns controlled values and records requests. Keep frame layout, application decisions and API calls separate. For a new feature, start with the smallest module that owns the decision. Share code across products only when they have the same requirements.

Before submitting, read the diff as a reviewer. Remove dead branches, duplicate calculations, temporary diagnostics and unrelated changes. Trace one successful action and one failed action from the player input through the result. Keep refactoring separate from behavior changes so a reviewer can tell which changed the result.

## Write tests people can read

Put each test beside the code it checks. Use `Module.test.lua` for isolated rules and `Module.wow.test.lua` for behavior across the add-on with simulated game APIs. Both run automatically. Keep the browser journey and its fixtures under the add-on’s `tests/functional/`. Never register tests in the TOC. Add tooling tests to the package that owns the tool. Exercise shared tools with disposable add-ons so they work without Goldmaker.

Use the Lua 5.1 helpers in [packages/test-kit/src/spec.lua](packages/test-kit/src/spec.lua). The syntax follows [Vitest](https://vitest.dev/api/). A case should explain one outcome even when the reader sees only its name in CI.

```lua
describe("vendor profit", function()
    it("subtracts the stack buyout once", function()
        local stack = { quantity = 4, buyoutAmount = 98 }
        expect(pricing.vendorProfit(stack, 26)).toBe(6)
    end)
end)
```

Use `beforeEach` above the cases that need fresh data. Prefer specific checks such as `toBe`, `toContain` and `toBeNil`. Use `.not_` to negate a matcher because Lua reserves `not`. Keep each case independent. For a sequence of events that belongs together, keep all steps in one case. Cover missing data, boundary values and failure paths. Keep fake APIs out of runtime files.

For UI cases, load the [shared widget stubs](packages/test-kit/src/widgets.lua) in the suite’s Lua environment. Create fresh widgets in `beforeEach`. Keep related stories in focused files such as [Panel.post.wow.test.lua](src/goldmaker/src/Interface/Panel.post.wow.test.lua). `SUITE=Panel` runs all the panel files. `SUITE=Panel.post` selects one. Use UIForever for rendering and hit testing.

### Browser stories

Use Vitest for test cases and assertions. Use Playwright from strict TypeScript for browser interactions. Run `make functional-check` with Node 26 for a local type and style check. Use `pnpm run format` to apply formatting. The [shared TypeScript presets](https://github.com/tsconfig/bases) enable strict checks including unchecked index access. Narrow missing values explicitly. Avoid casts, non-null assertions and lint suppressions.

Group stories by player goal. Start each `it` with a fresh browser context and the smallest fixture it needs. The test must pass on its own and in any order. For example, [material shopping](src/goldmaker/tests/functional/materials.spec.ts) tests filtering separately from purchasing. A purchase starts with zero bought and checks the quantity after confirmation.

- Put reusable browser setup in `packages/test-kit`. The add-on owns its simulated data, keyboard input, canvas coordinates and named actions.
- Name the outcome in the test title. Keep setup, actions and visible assertions in short groups. Wait for a visible outcome before continuing. Use simulated trades only.
- Run one story with `pnpm --filter goldmaker exec vitest run materials.spec.ts -t "buys one day"` after building. Then run `make functional` for the entire suite.
- Import `it` directly from Vitest so Oxlint can check test titles, assertions, skips and focused tests. Oxlint enforces spacing after imports and around tests and assertion groups. Oxfmt handles formatting and import ordering. Run `pnpm run format`, then `pnpm run check`. Both checks run on PRs.

Prefer built-in rules from widely used, maintained tools. Check adoption and maintenance before proposing another dependency. Explain the gap it fills and avoid overlapping rules.

## Update tools

Change exact tool versions in `mise.toml`. Run `mise lock -p linux-x64,linux-arm64,macos-x64,macos-arm64` and review the generated checksums and URLs. Commit both files together. For a new tool, add its name to the scoped install in `make setup`. Keep the mise action and runtime versions aligned across workflows. Use pnpm from the workspace root. Keep pnpm aligned with the root `packageManager` field and commit `pnpm-lock.yaml`. Use `pnpm --filter <name> add -D` for package-specific development dependencies. Keep reusable tooling under `packages/` and use the workspace catalog for shared versions.

[Renovate](renovate.json) tracks GitHub Actions, mise tools, pnpm dependencies and the WoW skills release. Enable the [Renovate GitHub App](https://github.com/apps/renovate) for this repository to receive update PRs. Review them with the normal checks. Lua stays on 5.1 for client compatibility. For skill updates, review the upstream changes and run `pnpm skills:install` to refresh local copies.

## Validate

1. Add a regression case for a bug. Record whether it failed on the original code. Use pure Lua tests for rules and simulated WoW globals for event handling.
2. Run a focused suite, for example `make test ADDON=goldmaker SUITE=panel`. Run `make format ADDON=goldmaker` and `make ci`. Check the full add-on so references across TOC files are visible.
3. For UI changes, include a screenshot or recording if available. Identify the renderer, client build, language, UI scale and optional add-ons. Check empty, populated and incomplete data, then close and reopen the window. Say which checks remain.
4. For changed packager behavior, inspect the archive. It should contain one installable folder with no test fixtures, editor files or credentials.

## Change the publishing workflow

Read [ADR 0015](docs/adr/0015-curseforge-publishing.md) for package checks and [ADR 0016](docs/adr/0016-automatic-betas.md) for automatic Betas. Run `make test-tools` without credentials. Keep uploads out of PR checks. Use **preview** on main to verify the actual artifact. Follow the [operator guide](docs/research/curseforge.md) to check a submission. A new workspace has no CurseForge destination until a maintainer adds its listing, folder mapping, workflow variables and tests.

## Document the result

Update the player guide when a command, setting or workflow changes. Record durable decisions, evidence and trade-offs in the relevant add-on's docs. Include migration or rollback instructions for changes to saved data.

Use the [PR template](.github/pull_request_template.md) to explain the impact, verification and risks. Remove names, chat, tokens and account details from shared examples. Describe agent-assisted work accurately and review it before submitting.
