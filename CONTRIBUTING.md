# Contributing to dotwowaddons

Start with the [repository layout](README.md#repository-layout) and [project conventions](AGENTS.md). The same review expectations apply to human and agent-assisted changes.

## Set up the workspace

Install [mise](https://mise.jdx.dev/getting-started.html) on Linux, WSL or macOS. Review [mise.toml](mise.toml) before trusting it. From the repository root, run

```sh
mise trust
mise install --locked conda:make
mise exec -- make setup
mise exec -- make -j2 ci functional-check
```

The first install provides GNU Make. The setup target installs the project tools from [mise.lock](mise.lock). The checks build the add-on ZIPs and install the workspace dependencies from [pnpm-lock.yaml](pnpm-lock.yaml).

The examples below assume mise is active in your shell. Otherwise prefix commands with `mise exec --`. Run `make` to list the available targets. Use `ADDON=<name>` to select a folder under [src/](src/).

### Editor and API references

- [Zed](.zed/settings.json) runs StyLua on save. Install [Lua](https://zed.dev/extensions/lua) for LuaLS and [World of Warcraft TOC](https://zed.dev/extensions/wow-toc) for manifests. See the [workspace tasks](.zed/tasks.json) and the optional [WoW language server extension](https://github.com/TradeSkillMaster/wowlua-ls-zed).
- For VS Code, see the [workspace recommendations](.vscode/extensions.json). For other editors, run `mise exec -- wowlua_ls` over standard input and output. Each add-on sets its client target in `src/<name>/src/.wowluarc.json`.
- Run `make lint` for WoW API diagnostics. The normal `pnpm install` and `make dependencies` refresh the WoW API skills selected in [package.json](package.json) into the project's ignored `.claude/skills/` directory. `pnpm skills:install` is also available for an explicit refresh.

## Start an add-on

Choose an unused folder name. For example, to create and check a package called `bagnotes`, run

```sh
make new ADDON=bagnotes
pnpm --filter bagnotes test
pnpm --filter bagnotes build
```

The scaffold creates the package, its first load test and a player guide. It also updates the workspace lockfile. Confirm the client's interface number with `/run print(select(4, GetBuildInfo()))` before setting the TOC target.

Use the private namespace from `local name, addon = ...`. Add runtime files to the TOC in dependency order. Declare optional add-ons in the TOC and handle their absence. Each add-on must [work on its own](docs/adr/0001-independent-addons.md).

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

Put each test beside the code it checks. Use `Module.test.lua` for isolated rules and `Module.wow.test.lua` for behavior across the add-on with simulated game APIs. Both run automatically. Keep the browser journey and its fixtures under the add-on’s `tests/functional/`. Never register tests in the TOC. Add tooling tests to the package that owns the tool. Exercise shared tools with disposable add-ons so they work without dottrader.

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

For UI cases, load the [shared widget stubs](packages/test-kit/src/widgets.lua) in the suite’s Lua environment. Create fresh widgets in `beforeEach`. Keep related stories in focused files such as [Panel.post.wow.test.lua](src/dottrader/src/Interface/Panel.post.wow.test.lua). `SUITE=Panel` runs all the panel files. `SUITE=Panel.post` selects one. Use UIForever for rendering and hit testing.

### Browser stories

Use Vitest for test cases and assertions. Use Playwright from strict TypeScript for browser interactions. Run `make functional-check` for a local type and style check. Use `pnpm run format` to apply formatting. The [shared TypeScript presets](https://github.com/tsconfig/bases) enable strict checks including unchecked index access. Narrow missing values explicitly. Avoid casts, non-null assertions and lint suppressions.

Run `make functional` to test the panels in [UIForever](https://uiforever.com/app?flavor=forever). This requires internet access and installs Chromium. Find screenshots and JUnit results under `src/<name>/test-results/`. Use `UIFOREVER_HD=1 make functional` for guide images. To reproduce a CI job, copy the shard number and total from the [browser workflow](.github/workflows/functional.yml) into `make functional SHARD=<number>/<total>`.

Group stories by player goal. Start each `it` with a fresh browser context and the smallest fixture it needs. The test must pass on its own and in any order. For example, [material shopping](src/dottrader/tests/functional/materials.spec.ts) tests filtering separately from purchasing. A purchase starts with zero bought and checks the quantity after confirmation.

- Put reusable browser setup in `packages/test-kit`. The add-on owns its simulated data, keyboard input, canvas coordinates and named actions.
- Name the outcome in the test title. Keep setup, actions and visible assertions in short groups. Wait for a visible outcome before continuing. Use simulated trades only.
- Run one story with `pnpm --filter dottrader exec vitest run materials.spec.ts -t "buys one day"` after building. Then run `make functional` for the entire suite.
- Import `it` directly from Vitest so Oxlint can check test titles, assertions, skips and focused tests. Oxlint enforces spacing after imports and around tests and assertion groups. Oxfmt handles formatting and import ordering. Run `pnpm run format`, then `pnpm run check`. Both checks run on PRs.

Prefer built-in rules from widely used, maintained tools. Check adoption and maintenance before proposing another dependency. Explain the gap it fills and avoid overlapping rules.

## Update tools

Change exact tool versions in `mise.toml`. Run `mise lock -p linux-x64,linux-arm64,macos-x64,macos-arm64` and review the generated checksums and URLs. Commit both files together. For a new tool, add its name to the scoped install in `make setup`. Keep the mise action and runtime versions aligned across workflows. Use pnpm from the workspace root. Keep pnpm aligned with the root `packageManager` field and commit `pnpm-lock.yaml`. Use `pnpm --filter <name> add -D` for package-specific development dependencies. Keep reusable tooling under `packages/` and use the workspace catalog for shared versions.

[Renovate](renovate.json) tracks GitHub Actions, mise tools, pnpm dependencies and the WoW skills release. Enable the [Renovate GitHub App](https://github.com/apps/renovate) for this repository to receive update PRs. Review them with the normal checks. Lua stays on 5.1 for client compatibility. For skill updates, review the upstream changes; the next dependency install refreshes local copies from the pinned package automatically. `make dependencies` keeps third-party lifecycle scripts disabled and runs only our explicit skill-copy command.

## Validate

1. Add a regression case for a bug. Record whether it failed on the original code. Use pure Lua tests for rules and simulated WoW globals for event handling.
2. Run a focused suite, for example `make test ADDON=dottrader SUITE=panel`. Run `make format ADDON=dottrader` and `make ci`. Check the full add-on so references across TOC files are visible.
3. For UI changes, include a screenshot or recording if available. Identify the renderer, client build, language, UI scale and optional add-ons. Check empty, populated and incomplete data, then close and reopen the window. Say which checks remain.
4. For changed packager behavior, inspect the archive. It should contain one installable folder with no test fixtures, editor files or credentials.

## Change the publishing workflow

Read [ADR 0015](docs/adr/0015-curseforge-publishing.md) for package checks and [ADR 0016](docs/adr/0016-automatic-betas.md) for automatic Betas. Run `make test-tools` without credentials. Keep uploads out of PR checks. Use **preview** on main to verify the actual artifact. Follow the [operator guide](docs/research/curseforge.md) to check a submission. A new workspace has no CurseForge destination until a maintainer adds its [project ID](.github/scripts/curseforge.py), workflow variables and tests. Keep the project key, package folder and TOC basename identical.

## Document the result

Keep the root README focused on repository structure. Link to configuration and workflows for versions, commands and CI settings. Put installation steps, feature examples and screenshots in `docs/<name>/README.md`. Update that guide when a command, setting or workflow changes. Include migration or rollback instructions for changes to saved data.

Record durable decisions, evidence and trade-offs in the [architecture records](docs/adr/README.md) or the relevant add-on's docs.

Use the [PR template](.github/pull_request_template.md) to explain the impact, verification and risks. Remove names, chat, tokens and account details from shared examples. Describe agent-assisted work accurately and review it before submitting.
