# 0001 · Ship each add-on independently

Accepted · 2026-12-26 · [Workspace change](https://github.com/rmolinamir/dotwowaddons/pull/4) · [Ownership review](https://github.com/rmolinamir/dotwowaddons/pull/8)

## Why

A player may install only one add-on. An auction feature must never become a prerequisite for an unrelated product.
Developers still need one way to create, test and package each product.

## Decision

Each private pnpm workspace under `src/` owns its Lua source, TOC, saved data and tests.
The TOC is the manifest that tells WoW which files to load and in what order.
WoW loads Lua 5.1 source directly. Keep test builds unversioned.

```mermaid
flowchart LR
  Source["Add-on source and TOC"] --> Packager["packages/addon-tools"]
  Packager --> ZIP["dist/name.zip"]
  ZIP --> Game["Interface/AddOns/name"]
  Source --> Tests["Colocated Lua tests"]
  Kit["packages/test-kit"] --> Tests
  ZIP --> Preview["Disposable UIForever copy"]
  Fixtures["Add-on fixtures"] --> Preview
```

The root Makefile coordinates local commands. The same packager serves developers and CI.
GitHub policy belongs under `.github/`. Keep player guides and local references under `docs/name/`.

## Cost and checks

The packager must distinguish tests from runtime files in the same directory.
It rejects test entries in a TOC, missing or duplicate entries, linked paths and undeclared code.
It accepts supported assets without TOC entries. Never zip the workspace directory directly.

The [packaging tests](../../packages/addon-tools/test_addons.py) create two disposable products. They test isolation without importing Goldmaker.
Run `make test-tools` after changing the scaffold. Inspect the resulting ZIP for one matching directory and manifest.

Reconsider shared runtime code only when two products need the same behavior.
Each product must still ship a complete copy and work alone.
