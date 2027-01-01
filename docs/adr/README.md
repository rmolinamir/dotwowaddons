# Architecture decision records

Read the relevant records before you change a boundary. Each record explains a constraint, the decision it led to and the cost we accepted.

| If you plan to change… | Read |
|---|---|
| Add-on layout, packaging or shared code | [0001 · Independent add-ons](0001-independent-addons.md) |
| dottrader workflows, UI or game APIs | [0002 · Dependencies and entry points](0002-dottrader-boundaries.md) |
| Price sources, saved records or profit estimates | [0003 · Market evidence](0003-market-evidence.md) |
| Scanning, purchases, listings or cancellations | [0004 · Trade authority](0004-trade-authority.md) |
| Fixtures, browser speed or test location | [0005 · Test isolation](0005-test-isolation.md) |
| Tools, dependency updates or GitHub checks | [0006 · Builds and merges](0006-builds-and-merges.md) |
| Provisional scan results, first-scan estimates or stale buyouts | [0007 · Live deals](0007-live-deals.md) |
| Matching sold auctions or using sale rates to rank suffixes | [0008 · Sale evidence](0008-sale-evidence.md) |
| Purchase plans, bag matching, deposits or relisting costs | [0009 · Resale plans](0009-resale-plan.md) |
| Gear buyers, competing rolls and shortlist order | [0011 · Gear recommendations](0011-gear-recommendations.md) and [0010 · Original gear guide](0010-gear-demand.md) |
| Saved watch rules, alerts and personal trading results | [0012 · Watchlists and flips](0012-watchlists-and-flips.md) |
| Automatic price checks and multi-price merchant purchases | [0013 · Live checks and vendor depth](0013-live-checks-and-vendor-depth.md) |
| doteditmode, Edit Mode and persistent screen anchors | [0014 · Native alignment](0014-native-alignment.md) |
| CurseForge projects, credentials, upload checks or recovery | [0015 · Publish the tested ZIP](0015-curseforge-publishing.md) |
| First upload, automatic updates and release channel | [0016 · Publish automatic Betas](0016-automatic-betas.md) |
| dottrader folder, TOC and ZIP names | [0017 · Use one dottrader install name](0017-dottrader-installation.md) |
| dottrader startup, commands and saved data | [0018 · Start dottrader independently](0018-dottrader-startup.md) |

## When a decision changes

1. Read the current record and its linked tests.
2. Describe the new constraint and the alternatives you considered.
3. Add the next numbered record. Include the evidence, costs, verification steps and any migration or rollback plan.
4. Link the new record from the old one. Mark the old record as superseded.
5. Update this index and the affected guides.

Keep the original reasoning. A later maintainer may need it to understand an older save file or reproduce a build.
