# dotwowaddons

Independent World of Warcraft add-ons. Each folder under `src/` is a private pnpm workspace package with its own manifest, saved data, tests and release archive.

You can use both add-ons for free and modify them for personal use. See the [All Rights Reserved license](LICENSE) for contributions, reuse and distribution.

[**doteditmode**](docs/doteditmode/README.md) adds two alignment grids to Edit Mode on WoW Forever. Pin any corner, edge midpoint or center of a supported frame to a point on the screen. Keep the relationship when the display size changes.

[**dottrader**](docs/goldmaker/README.md) helps players evaluate ways to earn gold on WoW Forever. It ranks vendor returns, suffix gear, price dips and disenchant estimates. Use [Materials](docs/goldmaker/README.md#choose-a-quantity-in-materials) to compare stack prices with your weekly sales. Review buyouts, bag listings and cancellation fees in the panel. Each trade requires a separate confirmation. The [24-hour estimate](docs/goldmaker/PRICING.md#one-24-hour-post) shows how an expired auction can change a buying decision.

## Try doteditmode

Extract `dist/doteditmode.zip` into `Interface/AddOns/`. Open **Edit Mode → Player Frame** and use **Alignment**. Choose the top-left square in the first grid and the center in the second. Click **Zero → Apply** to preview the corner at screen center. Use Blizzard’s **Save** or **Revert Changes**. See the [illustrated guide](docs/doteditmode/README.md) for supported frames, offsets and limits.

Build with `make build ADDON=doteditmode` or open it in UIForever with `pnpm --filter doteditmode dev`.

## Try dottrader

The former Goldmaker is now **dottrader**. It keeps the `goldmaker` installation folder, `goldmakerDB` and the `/goldmaker` shortcut. The new `/dottrader` command works the same way.

Build from the repository root with `make build ADDON=goldmaker`. Extract `dist/goldmaker.zip` into your Forever client's `Interface/AddOns/`. Enable dottrader and select the **dottrader** tab beside **Auctions**.

Choose **Scan for gear** to find [underpriced rolls](docs/goldmaker/README.md#why-this-tunic-appeared) or **Find vendor bargains** for merchant profits. TSM is optional. You can check a listing while the scan runs. **Check price** verifies the offer. **Review buy** opens a review. Click **Back** to leave without spending. Only **Confirm Buy** submits a purchase.

Open **Expert list & tools** to see the full queue and filters. Double-click a suffix row or select it and click **Appraise** beside the item name. **Back to list** returns to your results. See the [player guide](docs/goldmaker/README.md) for screenshots, sale history and limits.

Use the [gear guide](docs/goldmaker/README.md#find-a-buyer-for-a-suffix) to see the buyer, maximum purchase price, relist estimate and verdict. The 634 built-in rolls work on a fresh install. Forever Leveling BiS can add calculated matches between guide levels.

Use [Smart Watchlists](docs/goldmaker/README.md#save-a-smart-watch) to save a roll or a search. [My Flips](docs/goldmaker/README.md#review-my-flips) shows the estimated net from confirmed resales. [Live checks](docs/goldmaker/README.md#follow-the-selected-result) follow one offer at a time. [All below vendor](docs/goldmaker/README.md#buy-across-several-prices) checks how many profitable units you can afford.

## Other Forever projects

See the [original alignment experiment](docs/research/edit-mode.md) and [other add-on ideas](docs/research/forever-ideas.md). Each add-on has its own ZIP.

## Publishing

Each merge to `main` builds both ZIPs in [Build and publish add-ons](https://github.com/rmolinamir/dotwowaddons/actions/workflows/curseforge.yml). Download the `tested-addons` artifact for local installs. The workflow submits each add-on's first build and each subsequent change to its installed files as a CurseForge Beta. CurseForge publishes the file after approval. See the [publishing guide](docs/research/curseforge.md) to check a submission or pause one add-on.

## Contribute

Read the [architecture decisions](docs/adr/README.md) before you change packaging, runtime boundaries, pricing, trading, testing or CI.

See [CONTRIBUTING.md](CONTRIBUTING.md) for the review process and [AGENTS.md](AGENTS.md) for repository conventions. GitHub includes forms for [bug reports](.github/ISSUE_TEMPLATE/bug_report.yml) and [feature requests](.github/ISSUE_TEMPLATE/feature_request.yml), plus a [pull request template](.github/pull_request_template.md).

## Develop

Install [mise](https://mise.jdx.dev/getting-started.html) on Linux, WSL or macOS. Open the repository root and review [mise.toml](mise.toml) before trusting the project. The workflows pin the same mise release.

```sh
mise trust
mise install --locked make
mise exec -- make setup
mise exec -- make ci
```

With mise activated in your shell, use the shorter `make` commands below. Otherwise prefix them with `mise exec --`. The first install bootstraps GNU Make itself. Setup installs only the eight project tools so unrelated global mise tools do not need entries in [mise.lock](mise.lock).

Mise pins GNU Make, Python, Node, pnpm, Lua and its compiler, StyLua, wowlua-ls and GitHub CLI. Make and Lua use prebuilt packages. The lockfile includes checksums for x86-64 and arm64 on Linux and macOS. The shared [pnpm lockfile](pnpm-lock.yaml) pins the Playwright and TypeScript packages. Playwright installs its matching Chromium build. WoW loads Lua source in TOC order. The syntax check uses `luac -p` and ships no bytecode.

| Command | Purpose |
|---|---|
| `make` | List commands |
| `make setup` | Install locked project tools with mise |
| `make check` | Validate manifests, declared files and package boundaries |
| `make syntax` | Parse runtime and test files with Lua 5.1 |
| `make lint` | Run Forever-aware diagnostics on game code |
| `make format` | Format Lua sources and tests with StyLua and verify the resulting syntax tree |
| `make format-check` | Report formatting drift without changing source files |
| `make test` | Run Lua unit tests, including mocked game APIs |
| `make unit` | Run Lua and tooling unit tests |
| `make functional-check` | Install locked dependencies, type-check TypeScript and run Oxlint and Oxfmt with Node 26 |
| `make functional` | Build the add-ons and test their panels in UIForever with Chromium |
| `make build ADDON=goldmaker` | Run checks and tests, then create `dist/goldmaker.zip` |
| `make ci` | Run tooling regression tests and build all add-ons |
| `make clean` | Remove generated ZIPs for current add-ons |

Omit `ADDON` for all products. GitHub Actions runs `make functional-check` and `make ci` for pushes to main and pull requests and attaches the tested ZIPs as artifacts. Extract a selected ZIP into the client's `Interface/AddOns/` folder. Each archive contains one top-level folder.

### Work on a single package

```sh
pnpm install --frozen-lockfile
pnpm --filter goldmaker test
pnpm --filter goldmaker build
make functional ADDON=goldmaker
```

Use `pnpm test` or `pnpm build` at the root to cover all add-ons. `pnpm run functional` builds and runs the packages that have a browser suite. Shared development code lives under `packages/*` and is linked with `workspace:*`. The test kit has no in-game dependencies.

### Editor setup

- **Zed** — Install [Lua](https://zed.dev/extensions/lua) for highlighting and LuaLS, plus [World of Warcraft TOC](https://zed.dev/extensions/wow-toc) for manifests. Standard LuaLS reads `.luarc.json`. Run `make setup` before saving Lua buffers. Zed uses local StyLua on save and provides Make tasks. Run `make lint` for Forever API checks.
- **Optional WoW completions in Zed** — [TradeSkillMaster’s Zed extension](https://github.com/TradeSkillMaster/wowlua-ls-zed) has public source. At the time of review it was absent from the [Zed registry](https://github.com/zed-industries/extensions/blob/main/extensions.toml). Follow its **Install Dev Extension** instructions. Only after it loads, use the extension’s Lua language server selection to disable duplicate LuaLS diagnostics.
- **VS Code** — Install the workspace recommendations for [wowlua-ls](https://github.com/TradeSkillMaster/wowlua-ls) and [StyLua](https://github.com/JohnnyMorganz/StyLua). If another Lua server reports duplicate errors, disable that server for this workspace.
- **Other editors** — Use `mise exec -- wowlua_ls` over stdio. Each add-on owns a `.wowluarc.json` for its target and optional globals. Keep test mocks outside the game workspace diagnostics. Static checks can miss misspelled methods on dynamic tables. Keep adapter tests and verify actual behavior in the client.

### Libraries

[LuaRocks](https://luarocks.org/) manages regular Lua packages. WoW loads only the code available to its client. Keep build tools out of the game ZIP. Declare optional companion add-ons in the TOC and guard their calls. If a shared runtime library becomes necessary, evaluate pinned library embedding with the [BigWigs packager](https://github.com/BigWigsMods/packager). The current build has no third-party runtime libraries to resolve.

### Test conventions

Put Lua tests next to the module they exercise. For example, `Valuation/Suffix.test.lua` loads the suffix rules alone. Use `*.wow.test.lua` for cases that need the add-on’s simulated client. The shared runner discovers both forms and starts a fresh Lua process per file. WoW cases reload `tests/wow_stubs.lua` before each case.

Run `make test ADDON=goldmaker SUITE=history` for the history module or `SUITE=Market/History` to qualify it by directory. Use `make ci` before packaging for others.

### Open dottrader in a browser

From the root, with mise activated and a graphical desktop available, run

```sh
pnpm install --frozen-lockfile
pnpm dev
```

This builds dottrader, installs Chromium if needed, opens [UIForever](https://uiforever.com/app?flavor=forever) and uploads a temporary copy with simulated auctions, sales and trading. It requires internet access. The panel opens automatically. Try selecting the Lunar Wand, then click **Materials** to explore the sample market. No WoW login or TSM installation is required.

Close Chromium to exit. Run the command again after editing Lua to rebuild and reload. Use `pnpm dev --smoke` to check for a sample listing and exit automatically. The root defaults to dottrader. Each add-on with a preview can also run via `pnpm --filter <name> dev`.

### Browser functional tests

After setup, run `make functional`. This installs the locked Playwright dependencies and Chromium headless shell. The test opens [UIForever](https://uiforever.com/app?flavor=forever) in a fresh browser profile. doteditmode uses the game ZIP. The trading suite also uses a test ZIP with sample auctions and sales. Only install the ZIP from `dist/` in WoW.

Vitest runs up to two spec files in parallel per add-on locally. Each player story gets a fresh browser context and ZIP import. Run one story after building and installing Chromium with `pnpm --filter goldmaker exec vitest run materials.spec.ts -t "buys one day"`. Playwright clicks the rendered controls and reads widget text through the simulator console. Tests use a smaller canvas for faster rendering. Use `UIFOREVER_HD=1 make functional` for player guide screenshots. Find screenshots and JUnit results under `src/<name>/test-results/`. To run it on GitHub, choose **Actions → Functional tests (UIForever) → Run workflow**. Every pull request starts the unit job and five Vitest shards in parallel. The unit job also checks types and formatting. The browser jobs package directly from the validated manifest and skip the unit suite. Each shard uploads its own results. The required `functional` check passes only when every shard succeeds. Use `make functional SHARD=1/5` to reproduce one shard. A newer push cancels the previous browser run for that PR. Manual runs remain available for diagnostics. Pushes to main only repeat the fast checks. Check real auction events, saved data across reloads and companion add-ons in the game.

## Start another add-on

```sh
make new ADDON=bagnotes
pnpm --filter bagnotes test
pnpm --filter bagnotes build
```

The generator creates a private pnpm package, updates the workspace lockfile and adds a Forever manifest, a private Lua namespace, a named load test using the shared Lua helpers and a short guide. Confirm the target interface with `/run print(select(4, GetBuildInfo()))`. Choose the correct interface for each add-on independently.

## Ownership

| Path | Responsibility |
|---|---|
| `src/<name>/package.json` | Workspace scripts and development dependencies |
| `src/<name>/src/` | Runtime modules, manifest, assets and colocated Lua tests |
| `src/<name>/tests/wow_stubs.lua` | Optional simulated client for this add-on |
| `src/<name>/tests/functional/` | Playwright specs, panel driver and optional simulator fixtures |
| `packages/test-kit/src/` | Shared Lua test helpers, manifest loader and UIForever browser adapter |
| `packages/addon-tools/` | Local scaffolding, packaging, toolchain checks and their tests |
| `docs/<name>/` | Player guide, decisions, research and client checks |
| `.github/scripts/` | GitHub merge policy and its regression tests |

Keep each add-on usable alone. Use the private table from `local name, addon = ...` and prefix saved variables and slash registrations with the product name. Never load a sibling's files. Keep optional provider calls in that product's integrations. Introduce shared runtime code only when independently shipped products need the same behavior and can package it separately.

Declare runtime Lua and XML files in the manifest in load order. The packager excludes `*.test.lua` and rejects any manifest that lists a test. Keep docs, test data and local captures outside runtime folders. The packager rejects duplicate or missing entries, links, paths outside the add-on and undeclared code.

Run `pnpm skills:install` after installing dependencies to copy the 11 selected [WoW development skills](https://github.com/JBurlison/WoWAddonAPIAgents) into this checkout’s `.claude/skills/`. The root package selects the release and skills. The pnpm lockfile pins the commit and archive integrity. The authored dottrader skill stays in `.agents/skills/goldmaker/`. No skills ship in the game ZIP.
