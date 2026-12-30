# Persistent alignment in Forever Edit Mode

Research and simulator prototype · 2026-12-30 · [Implemented as doteditmode](../doteditmode/README.md)

**The native layout can store the example.** In UIForever, the Player Frame kept its top-left corner 12 UI units right and 10 units below the center after a UI reload. The prototype added controls immediately below Blizzard’s settings. The preview lives outside the Goldmaker package.

![A test Alignment panel attached to the native Player Frame settings in UIForever](edit-mode-preview.png)

## What the player would do

1. Open **Edit Mode** and click the Player Frame.
2. Pick the top-left square in **Frame point** and the center square in **Screen point**. Enter X and Y offsets, or use **Keep current position** to compute them. The prototype uses fixed offsets.
3. Click **Apply** to preview the change. Keep the normal **Revert Changes** and **Reset To Default Position** actions. Use Blizzard’s **Save** to commit the layout. A preset needs a custom copy.
4. Change resolution or UI scale. The corner should stay at the same offset from the center. A pixel distance can change because the offset is in UI units.

The two grids answer different questions. Which part of the frame stays fixed? What does it stay fixed to? A single “align left” command would lose one of those choices.

~~~mermaid
flowchart LR
  Pick[Select a native system] --> Inspect[Read its current anchors]
  Inspect --> Safe{Single editable point and out of combat?}
  Safe -->|No| Read[Explain the limitation]
  Safe -->|Yes| Choose[Choose two points and offsets]
  Choose --> Apply[Apply a pending position]
  Apply --> Revert[Native revert]
  Apply --> Save[Native save to a custom layout]
  Save --> Reload[Read back and verify]
~~~

## Evidence

- The [Forever manifest](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Blizzard_EditMode.toc) loads shared Edit Mode code and [Camelot overrides](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Camelot/EditModeManagerOverrides.lua). Some systems are hidden for this flavor. A frame name in the registry alone does not establish that the player can edit it.
- The [layout structures](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/EditModeManagerDocumentation.lua#L160-L212) carry a system ID, an optional system index, an anchor and an optional second anchor. The first anchor stores the frame point, relative frame name, relative point and two offsets. This represents a persistent relationship without a second database of absolute screen positions.
- [Position changes](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Shared/EditModeManager.lua#L316-L385) multiply the frame offsets by its scale. [Applying the stored position](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Shared/EditModeSystemTemplates.lua#L350-L382) divides by the current scale. To keep the same appearance when changing anchor points, first convert both points to the same UI coordinate system. Subtract the reference point from the frame point. Convert the result to the frame’s scale only when calling the frame API.
- The [settings dialog](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Shared/EditModeDialogs.lua#L537-L663) attaches to the selected system, rebuilds its controls from pools and lays itself out again. I found no public registration method for arbitrary new rows in [the Edit Mode API](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/EditModeManagerDocumentation.lua#L1-L156). Use a companion section anchored to the dialog. Do not change the built-in pools or add unknown settings to the stored layout.
- The [save path](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Shared/EditModeManager.lua#L1655-L1683) prepares each frame before saving. [Some systems break their snap or force a corner](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Shared/EditModeSystemTemplates.lua#L107-L115). Native [magnetic positioning](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Shared/EditModeSystemTemplates.lua#L766-L807) also checks anchor dependencies. Reject unsupported systems and circular references.

## What the prototype proved

I used a fresh browser context in [UIForever](https://uiforever.com/app?flavor=forever), build `1.60.1.71542`, interface `16001`, out of combat. No player data was imported.

1. Opened the native manager, selected `PlayerFrame` and confirmed that `EditModeSystemSettingsDialog.attachedToSystem` was the selected frame.
2. Attached the two grids and a temporary Apply button. The button called the pending position path with `TOPLEFT` relative to `UIParent` at `CENTER`, X `12`, Y `-10`. Read the same values after preparation and reapplication.
3. Made a disposable character layout called `AnchorLab` through the manager. Read `C_EditMode.GetLayouts()` before and after `/reload`. The name, points, reference and offsets survived. The displayed frame’s actual position after reload also measured (+12, −10) relative to center.
4. Resized a separate test parent from 800 × 500 to 1200 × 800. Its child retained the same offsets from the parent center.
5. In another fresh session, saved the same relationship on the Player Frame. Switched the simulator's display size twice. Read the saved layout again and measured the frame relative to the actual screen center after each change.

| Display | Reported UI scale | Actual corner offset from center, in UI units | Stored relationship |
| --- | --- | --- | --- |
| 2560 × 1440 | 0.64 | (+12, −10) | TOPLEFT to CENTER |
| 3440 × 1440 | 0.64 | (+12, −10) | TOPLEFT to CENTER |
| 1920 × 1080 | 0.71 | (+12, −10) | TOPLEFT to CENTER |

To repeat the measurement, multiply the Player Frame's left and top values by its scale and subtract the two coordinates from `UIParent:GetCenter()`. Read the matching system's anchor in `C_EditMode.GetLayouts()` as a separate check. An unchanged record alone cannot prove where the frame was drawn.

The simulator reports the Player Frame as protected. This experiment cannot establish live permission, server persistence, behavior in combat or freedom from taint. Blizzard can also change internal mixins between builds.

## First implementation and limits

Start with a standalone package under `src/` with its own TOC. Keep geometry pure. A client adapter handles selection, limits and the native pending-change path. The view only displays the two points, X, Y, reset and apply. Use native layout storage for supported relationships. Keep only add-on preferences in SavedVariables.

- Start with a single selected Player Frame in a disposable custom layout. Observe selection changes, hide with the dialog, discard a pending preview on layout switch and refuse to move protected frames in combat. Never automatically reapply a stale preview on leaving combat.
- Test normal Save, Revert, Reset, layout switch, rename, reload and logout in the real Forever client. Verify other frames and action buttons still work. Compare two UI scales, 16:9 and ultrawide. Check for blocked actions and taint before expanding the supported list.
- Later candidates include snap to a sibling, mirrored offsets and equal spacing. A one-time distribution is simpler than a permanent chain of dependencies. Skip multi-anchor, managed and forced-corner frames until each has its own test.
- If the client refuses the change, limit that system to an alignment preview with measured offsets. Never fight the native layout with an update loop.

## Existing options

[Edit Mode Anchors](https://www.curseforge.com/wow/addons/edit-mode-anchors) is the nearest match. Its author reports mainly Retail testing. [Edit Mode Enhanced](https://www.curseforge.com/wow/addons/edit-mode-enhanced) expands the set of editable controls. [Forever UI Studio](https://www.curseforge.com/wow/addons/foreveruistudio) supports measurement and design. [WindwardUI](https://www.curseforge.com/wow/addons/windwardui) targets automatic layout changes across screens.

The first comparison should be with Edit Mode Anchors on the target Forever build. Test the same corner-to-center relationship, native undo, save and a display change. Build a new add-on only if a simpler two-grid workflow or demonstrated Forever compatibility improves that experience.
