# 0018 · Start dottrader independently

Accepted · 2027-01-01 · Supersedes the command aliases and history transfer in [0017](0017-dottrader-installation.md).

## Why

The first renamed build let another installation take over auction events and commands until logout. The same ZIP could then behave differently depending on which other folders the player had enabled. It could also start with data from another add-on.

## Decision

- The [command handler](../../src/dottrader/src/Interface/Commands.lua) registers only `/dottrader`. [Main](../../src/dottrader/src/Main.lua) connects auction events on every startup.
- The [market adapter](../../src/dottrader/src/Integrations/Market.lua) reads only `dottraderDB`. It opens the market for the current region, realm and auction house on first use.

Players must update macros and enable only one copy. Existing dottrader saves keep their history. A player with data only under another name starts with an empty history.

## Verify and roll back

Run the [command](../../src/dottrader/src/Interface/Commands.wow.test.lua) and [market](../../src/dottrader/src/Integrations/Market.wow.test.lua) tests. In Forever, check that `/dottrader ui` opens the panel and that watches persist after a full exit and restart. To roll back, restore the matching [folder and save](../dottrader/README.md#saved-data) with WoW closed.
