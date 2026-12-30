# 0012 · Watch opportunities and measure completed flips

Accepted · 2026-12-30. Extends [market evidence](0003-market-evidence.md), [sale evidence](0008-sale-evidence.md) and [resale plans](0009-resale-plan.md).

## Problem

A player can inspect one promising roll but must repeat the same search each visit.
The ledger totals cannot tell the player which item earned gold. A large asking price can hide repeated losses on expired posts.

## Decision and implementation plan

Keep two separate features in Goldmaker. A watch rule asks whether to inspect a listing. A flip record asks what happened to money already spent.
Both belong to the character and market that own the existing ledger. Neither changes the market price model.

~~~mermaid
flowchart LR
  Offers[Scan batches and searches] --> Match[Evaluate saved rules]
  Match --> Alert[Badge and optional sound]
  Match --> Queue[Matching rolls]
  Queue --> Card[Appraise and check]
  Card --> Review[Review]
  Review -->|Player confirms and server verifies| Lot[Paid lot]
  Lot --> Post[Matched auction ID]
  Post -->|Expired or canceled| Lot
  Post -->|Verified full sale| Closed[Completed flip]
  Post -->|Partial or ambiguous| Unknown[Unresolved]
  Closed -->|Known positive result| Wins[Previous wins]
  Wins --> Match
~~~

### 1. Smart Watchlists

- Save an exact roll from its appraisal. Also support named rules for text, builds, guide picks, previous winners or all suffix gear. Match comma-separated alternatives literally. Keep custom limits for buyout, return, exact sales and turnover independent of ordinary deal filters.
- Prefer personal outcomes for turnover. Show a TSM regional rate as base-item evidence. Missing data cannot satisfy a positive threshold. A free-form watch without a price threshold can include unpriced gear.
- Evaluate available offers during scan batches. Show a count and a separate list. Deduplicate overlapping rules. Keep selected offers stable. A sound is optional and must not repeat on every repaint. Pausing, editing and removing a rule must work without a new scan.
- Use the ordinary item appraisal, price check and confirmation. Neither an alert nor a rule can authorize a purchase.

### 2. My Flips

- Extend the existing paid lot instead of guessing which bag item or sale belongs to it. Preserve the link, quantity, purchase source and time. Keep the posting history through expiry, cancellation and reposting. Distinguish a refundable deposit on an active post from a lost deposit.
- Only a verified complete sale of a matched lot closes a flip. A missing auction, a manual price observation or an unrelated sale cannot close one. An ambiguous partial return remains unresolved. Keep legacy records readable without inventing dates or costs.
- On a faction sale use the existing integer-copper proceeds rule. Subtract the original purchase and accumulated lost deposits and cancellation fees once. Leave unknown fees or cuts unknown. Label the result as modeled net on a confirmed sale. It does not prove the gold has arrived in the mailbox.
- Show recent results and open cost separately. Count unresolved records. Drill into the original purchase, listing attempts and proceeds. Keep only bounded recent closed history. Preserve open lots for matching. Do not credit merchant receipts without evidence.

### 3. Delivery and checks

Keep records and arithmetic independent of frames. Application services supply the views. Integrations supply clocks, client events and sound. Interface renders native controls and read-only chat summaries.
Ship the same unversioned ZIP without any new dependency. Test market isolation, repeated events, partial fills, unknown rates, overlapping matches, missing providers, navigation and exit without spending.

Example. Buy for 1g. Lose 5s twice on expired listings. A verified 3g faction sale leaves 2g 85s after the cut. The modeled gain is 1g 75s. A returned final deposit does not change it.

## Alternatives and rollback

A second transaction ledger could diverge from bag matching. An account-wide list would silently apply one economy's thresholds to another.
Use additive fields on the character ledger. Older builds ignore them. Back up saved variables before rollback. An older build cannot maintain a history it does not understand.
