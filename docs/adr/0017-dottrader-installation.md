# 0017 · Use one dottrader install name

Accepted · 2026-12-31 · Supersedes the separate trading install name in [0015](0015-curseforge-publishing.md). Extends [0001](0001-independent-addons.md) and [0003](0003-market-evidence.md).

## Why

The trading add-on kept its original folder when its display name changed. A player looking for dottrader could miss the installed copy, install the archive twice or remove the wrong folder. The same mismatch affected package commands and release checks.

WoW stores [account data](https://warcraft.wiki.gg/wiki/SavedVariables) by add-on name. Renaming a ZIP alone leaves the old install name in place. Changing the install folder makes WoW look for another save.

## Decision

Use `dottrader` for the workspace folder, TOC basename, ZIP, tab and command. Keep the existing CurseForge listing. The [publisher](../../.github/scripts/curseforge.py) verifies the contents under the project name and links the guide for the exact build. Release checks include file paths, so changing the install folder creates a new Beta.

Keep `/goldmaker` as a command alias. Preserve the existing market keys, watches, sales and character ledgers. Only `dottraderDB` belongs to the new TOC.

~~~mermaid
flowchart TD
    Loaded[dottrader ADDON_LOADED] --> New{Existing dottraderDB?}
    New -->|Yes| Keep[Keep the new save]
    New -->|No| Old{Previous table available?}
    Old -->|Yes| Import[Adopt the table for all markets]
    Old -->|No| Fresh[Create a market on first use]
~~~

The [installation adapter](../../src/dottrader/src/Integrations/Installation.lua) reads saved data after [ADDON_LOADED](https://warcraft.wiki.gg/wiki/Event:ADDON_LOADED). A copied save can supply the previous table. If both versions are enabled, the optional dependency loads the original first. Only the original handles auctions in that session. Sharing the table through logout preserves subsequent activity during the transfer. The player then removes the old install.

If an updater removed the previous folder, WoW cannot supply its saved data from that path. The player must [copy the old save](../dottrader/README.md#keep-your-trading-history) before first use. Never merge two histories automatically. The same transaction could otherwise count twice.

## Verify and roll back

Run the [installation cases](../../src/dottrader/src/Integrations/Installation.wow.test.lua) and inspect the ZIP for one folder and one matching TOC. In Forever, check the tab count, watches and ledger before and after a full exit. Use a backup account save. To roll back, restore the previous folder and matching save with the game closed.
