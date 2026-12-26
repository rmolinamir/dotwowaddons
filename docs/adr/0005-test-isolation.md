# 0005 · Give each test its own starting state

Accepted · 2026-12-26 · [Isolation changes](https://github.com/rmolinamir/dotwowaddons/pull/8) · [Performance changes](https://github.com/rmolinamir/dotwowaddons/pull/12)

## Why

The old browser journey bought gear before buying five units of cloth. The cloth test expected six total purchases.
It could pass in sequence and fail on its own. A shared session also made retries depend on earlier failures.

## Decision

| Scope | Starting state | What it can establish |
|---|---|---|
| `Module.test.lua` | A fresh Lua process with selected modules | Rules, arithmetic and boundary cases |
| `Module.wow.test.lua` | Simulated game globals and TOC order, reset before each case | Events, adapters and coordination |
| `tests/functional/*.spec.ts` | A fresh Chromium session for each Vitest story | Visible controls and player outcomes in UIForever |
| Live Forever | A real character, client and server | Permissions, event timing, persistence and actual provider compatibility |

```mermaid
flowchart LR
  Build["Game ZIP"] --> Clean["Clean installation story"]
  Build --> Copy["In-memory ZIP copy"]
  Fake["Simulated prices and trades"] --> Copy
  Copy --> Fresh["Fresh browser per story"]
  Fresh --> Click["Click rendered controls"]
  Click --> Verify["Read visible widget text"]
  Verify --> Report["JUnit and screenshots"]
```

The [driver](../../src/goldmaker/tests/functional/goldmaker.ts) owns canvas positions and keyboard input.
The [stories](../../src/goldmaker/tests/functional/) own assertions. Use native Vitest imports so lint rules recognize the tests.
Pause the simulated review clock during automated interactions. The Lua tests advance time explicitly.
The interactive preview and game client retain their normal clocks.

## Performance and limits

Browser startup took under 0.1 seconds in one local trace. Loading the simulator, rendering and repeated coordinate checks took much longer.
Early ZIP import sometimes showed an active add-on before its commands existed. Keep the initial load and explicit reload.

Use a smaller viewport, retire each welcome handler after one use and measure the canvas once per fixed layout.
If a story changes the viewport or console layout, measure again.
Use `UIFOREVER_HD=1 make functional` for guide images.

| Same 12 stories, five runners | Slowest browser job | Sum of story times |
|---|---:|---:|
| [Before](https://github.com/rmolinamir/dotwowaddons/actions/runs/51997558987) | 337 s | 1,026.9 s |
| [After](https://github.com/rmolinamir/dotwowaddons/actions/runs/51998943027) | 152 s | 478.3 s |

These are two runs. Hosted performance varies. The sum measures work across runners, not elapsed time.
Compare the same stories and check unique JUnit results before accepting another speed improvement.
