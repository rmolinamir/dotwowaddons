# 0017 · Use one dottrader install name

Accepted · 2026-12-31 · Supersedes the separate trading install name in [0015](0015-curseforge-publishing.md). Extends [0001](0001-independent-addons.md) and [0003](0003-market-evidence.md).

Partly superseded by [0018](0018-dottrader-startup.md) for command registration and saved data. The install name and release checks still apply.

## Why

The trading add-on kept its original folder when its display name changed. A player looking for dottrader could miss the installed copy, install the archive twice or remove the wrong folder. The same mismatch affected package commands and release checks.

WoW stores [account data](https://warcraft.wiki.gg/wiki/SavedVariables) by add-on name. Renaming a ZIP alone leaves the old install name in place. Changing the install folder makes WoW look for another save.

## Decision

Use `dottrader` for the workspace folder, TOC basename, ZIP, tab and command. Keep the existing CurseForge listing. The [publisher](../../.github/scripts/curseforge.py) verifies the contents under the project name and links the guide for the exact build. Release checks include file paths, so changing the install folder creates a new Beta.

## Initial rollout

The [original rollout](https://github.com/rmolinamir/dotwowaddons/blob/0dbceed629785fcbc188ab0f8217f3fcd8ca8c8f/docs/adr/0017-dottrader-installation.md) kept earlier command names and transferred history when the new save was absent. It let one copy handle auctions during the transfer and kept separate histories apart to avoid counting the same trade twice.
