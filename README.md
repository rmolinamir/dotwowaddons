# dotwowaddons

This pnpm workspace contains World of Warcraft add-ons that share development tools. Each add-on ships independently and owns its game code, saved data and tests.

For installation and in-game use, see the [doteditmode guide](docs/doteditmode/README.md) or the [dottrader guide](docs/dottrader/README.md).

## Repository layout

| Path | What belongs here |
| --- | --- |
| [`src/`](src/) | One workspace package per add-on. Start here for changes to game behavior. |
| [`packages/addon-tools/`](packages/addon-tools/) | Tools to create an add-on, validate its files and build its ZIP. |
| [`packages/test-kit/`](packages/test-kit/) | Lua test helpers, simulated game APIs and browser support shared across add-ons. |
| [`docs/`](docs/) | Player guides and reference material, grouped by add-on folder name. |
| [`docs/adr/`](docs/adr/README.md) | Architecture decisions and the reasons behind them. |
| [`docs/research/`](docs/research/) | Experiments, research and the [publishing guide](docs/research/curseforge.md). |
| [`.github/`](.github/) | Workflows, release and merge scripts, issue forms and the pull request template. |

## Inside an add-on

Start in `src/<name>/` for package scripts and browser tests. Open its inner `src/` for game code and Lua tests.

```text
src/<name>/
├── package.json             Package scripts and development dependencies
├── src/
│   ├── <name>.toc           Manifest and game load order
│   ├── Module.lua           Game code
│   ├── Module.test.lua      Unit tests for the module
│   └── Module.wow.test.lua  Tests that need simulated game APIs
└── tests/
    ├── wow_stubs.lua        Game API stubs for this add-on
    └── functional/          Browser tests and fixtures
```

Use the folder name to find the player guide at `docs/<name>/README.md` and the build at `dist/<name>.zip`. The ZIP contains one install folder named `<name>/`. The packager excludes tests and development files.

## Develop

Follow the [workspace setup](CONTRIBUTING.md#set-up-the-workspace) to build and test a checkout. To start a new package, use the [add-on scaffold](CONTRIBUTING.md#start-an-add-on).

The [Makefile](Makefile) lists available commands. [mise.toml](mise.toml) pins the tool versions. [pnpm-workspace.yaml](pnpm-workspace.yaml) defines package membership and shared dependencies.

[Contributing](CONTRIBUTING.md) · [Agent instructions](AGENTS.md) · [License](LICENSE)
