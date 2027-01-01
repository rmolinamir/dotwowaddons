# 0002 · Keep decisions independent of the WoW interface

Accepted · 2026-12-26 · [Source](../../src/dottrader/src/) · [Review](https://github.com/rmolinamir/dotwowaddons/pull/8)

## Why

A player can use the panel or paste a command from an external assistant.
Both paths need the same ranking and evidence. Neither needs an AI service inside WoW.
dottrader helps the player decide what to trade. The existing auction interface remains available.

The first implementation made the scanner depend on a UI function.
Market history also reached into pricing, which already needed that history.
A change to a renderer or price source could therefore break an unrelated calculation.

## Decision

Use the private table from `local _, addon = ...` for each add-on.
[Main.lua](../../src/dottrader/src/Main.lua) connects WoW events and providers at startup.
A port describes a capability, such as reading a base price. An adapter translates a specific API into that capability.

```mermaid
flowchart TD
  Main["Main.lua"] --> App["Application workflows"]
  Main --> Adapters["Integrations"]
  Panel --> Model["Shared presentation"]
  Commands --> Model
  Model --> App
  App --> Market["Market records"]
  App --> Value["Valuation rules"]
  App --> Ports["Injected functions"]
  Adapters -. implement .-> Ports
  Adapters --> WoW["WoW, TSM, AuctionDB"]
```

- Market owns variant keys, observations and the ledger. Valuation owns arithmetic and ranking.
- Application coordinates sales, scans, pricing and trades. It projects offers into data that either renderer can use.
- Integrations reads game state and optional providers. Interface owns widgets, text, selection and commands.

For example, Application records a sale in Market and then updates pricing. Undo removes the manual sale and invalidates cached estimates.
A record can exist without a provider.

## Consequences

The private table makes dependencies easy to hide. Review new calls in both directions.
Keep provider setup in one place. Test the missing, unavailable and successful cases.
The [offer test](../../src/dottrader/src/Application/Offer.test.lua) must run without widgets.
The [history test](../../src/dottrader/src/Market/History.test.lua) must run without a game client.

Create a separate add-on when a feature needs independent installation or a different player workflow.
Keep a new dottrader decision near the records and calculations it uses.
