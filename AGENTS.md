# Working in dotwowaddons

Open the [project guide](README.md) and the player guide under `docs/<name>/` before changing an add-on. Keep the change scoped to the requested behavior. Preserve unrelated edits.

## Pull requests

Push topic branches and open pull requests into `main`. Never push directly to `main`. Inspect the diff and resolve review feedback. Use `python3 tools/merge.py NUMBER` only for authorized changes after the unit and UIForever PR workflows and all other checks pass. Never override a failed, stale or missing check.

## Runtime

- Each `src/<name>` is a private pnpm workspace package. Ship only `src/<name>/src/` under the install folder `<name>`, with a matching TOC name. Colocate unit and functional tests in `src/<name>/tests/`. Put shared test helpers under `packages/test-kit/`. Update the TOC in dependency order when adding files.
- Use Lua 5.1 and the private namespace from `local _, addon = ...`. Keep globals limited to documented WoW integration points. Do not introduce runtime dependencies between products.
- Confirm the target client before choosing an API. Check the Forever declarations and the Blizzard template loading path. A passing static check cannot establish in-game availability.
- Keep sample prices, previews and tooling outside the package. Keep testing builds unversioned.

## goldmaker

- Keep pricing in integer copper. Preserve the distinction between daily asks, confirmed sales and base-item references. Never infer a sale from a missing auction.
- Pass optional providers to the application at startup. Keep unavailable values unknown. Test each integration when it is absent, unavailable and returning a result.
- Keep the panel and slash commands on the shared presentation model. Only submit a transaction from the visible confirmation button. Keep slash commands, scroll handlers, timers and event callbacks free of trade submission. Inject pricing and trading ports at startup, and use a fake trading adapter in browser tests.
- For visible changes, consult the [design references](docs/goldmaker/README.md#design-references-for-future-revisions). Distinguish a design preview, simulated tests and a real Forever run in your report.

## Checks

Use the locked mise toolchain. Run `mise exec -- make setup` after installing mise and GNU Make. Prefix Make commands with `mise exec --` when shell activation is unavailable.

Follow the [readability and test guidelines](CONTRIBUTING.md#keep-code-readable). Name each Lua behavior with `describe` and `it`. Use Vitest to run strict TypeScript specs with Playwright. Use `pnpm dev` for interactive Goldmaker previews. Run `make functional-check` for browser tooling changes.

For panel changes, run `make functional` to check the rendered controls in UIForever. Keep simulator fixtures out of the game ZIP.

Run a focused regression test while editing, then `make format ADDON=goldmaker` for Lua changes and `make ci` from the root. Substitute the affected add-on name where appropriate. Do not edit generated ZIPs or downloaded tools. Include the exact checks, outcomes and remaining client checks in the handoff. See [CONTRIBUTING.md](CONTRIBUTING.md).
