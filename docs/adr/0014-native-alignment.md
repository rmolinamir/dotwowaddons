# 0014 · Keep screen alignment in the native Edit Mode layout

Accepted · 2026-12-30 · Extends [independent add-ons](0001-independent-addons.md) and the [Edit Mode experiment](../research/edit-mode.md).

## Problem

A player wants the top-left corner of their portrait 12 units right and 10 units below the screen center.
A drag only shows today's position. Two layouts can look identical now and move differently on a wider display.
The player needs to see and change the relationship inside Edit Mode.

## Model and plan

Represent an alignment with a **frame point**, a **screen point** and signed X and Y offsets in UI units.
Each point has nine choices. X increases to the right. Y increases upward.
The screen is always `UIParent`. This avoids cycles between frames.

For each axis, the point is the near edge plus a fraction of the size. The fraction is 0, ½ or 1.
Multiply the frame's coordinates and size by its scale before comparing them with the screen.

- **Keep position** calculates the offset as the chosen frame point minus the chosen screen point.
- **Zero** sets both offsets to zero. The two points then coincide.
- **Apply** places the frame origin at the screen point plus the offset minus the frame point's local displacement.
  Divide each offset by the frame scale for `SetPoint`. Blizzard multiplies it back when recording the change.

Changing points or typing edits a local draft. Only **Apply** moves a frame.
Apply must reject an invalid number or a placement outside the screen before moving anything.
The player can discard the resulting preview with native **Revert Changes** or save it with normal **Save**.
A preset uses Blizzard's new layout dialog. There is no automatic save.

~~~mermaid
flowchart TD
  Select[Native settings open] --> Read[Inspect selected frame and layout]
  Read -->|Unsupported| Leave[Leave the native controls alone]
  Read -->|Supported| Draft[Pick points and offsets]
  Draft -->|Keep position or Zero| Draft
  Draft -->|Apply| Check{Still the same selection and layout?}
  Check -->|No| Read
  Check -->|Yes and safe| Pending[Set point and report native position change]
  Pending -->|Revert or Reset| Read
  Pending -->|Native Save| Layout[Blizzard layout]
  Layout -->|Reload or resize| Position[Client resolves both points]
  Draft -->|Close or combat| Discard[Discard the draft]
~~~

## Ownership

Ship doteditmode in its own workspace. Use the [native anchor structure](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/EditModeManagerDocumentation.lua#L160-L212).
The client already stores screen alignment per layout. A second database or an update loop could undo a player's drag, revert or layout switch.

| Module | Owns |
| --- | --- |
| Geometry | Point conversion, signed input, screen bounds and measurement in UI units |
| Application | Draft lifetime, feedback and a fresh eligibility check before Apply |
| Integrations | Selected system, layout identity, combat, scale and native pending changes |
| Interface | Two point grids, offset fields, feedback and placement next to the native dialog |
| Main | Startup, late loading and refresh events |

Attach a companion section to the existing dialog. Observe native updates through post-hooks.
Blizzard recycles its settings rows and exposes no registration method for extra rows in the inspected build.
Leave those pools and the native button handlers intact. If the section cannot fit below the dialog, move it to another edge.

## Limits and verification

Start with Player, Target, Focus, Minimap, Buffs and Debuffs. Check each system in UIForever before enabling it.
Require a selected registered system, a single screen anchor, a direct screen parent and a usable layout record.
Exclude managed frames, forced corners, second anchors and references to other frames. Never queue movement for the end of combat.
Recheck after native movement, scale changes and layout changes. On a failed write, try to restore the previous point.
See the [native change path](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Shared/EditModeManager.lua#L316-L385).

Test all point pairs at different scales, placement limits, stale selections and native failures in Lua.
Use a clean ZIP in independent UIForever stories. Measure actual positions after Apply, Revert and a saved layout reload.
Repeat with a different display size. Verify the live client's protected actions, combat, relog and saved layouts separately.

To roll back, use native Revert before saving or restore a previous layout after saving.
Disabling doteditmode removes the controls. Saved relationships remain part of the layout.
