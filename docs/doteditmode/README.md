# doteditmode

Choose which part of a frame stays attached to which part of the screen. When you change resolution, the anchor follows the screen. Blizzard’s Edit Mode owns the layout.

## Try the first alignment

1. Extract `dist/doteditmode.zip` into your Forever client’s `Interface/AddOns/` folder. Check for `Interface/AddOns/doteditmode/doteditmode.toc`.
2. Enable **doteditmode** and open **Esc → Edit Mode**. For a first test, use a copy of your layout.
3. Click the **Player Frame**. Find **Alignment** next to its normal settings.
4. Pick the top-left square under **Frame point**. Pick the middle square under **Screen point**.
5. Set **X** to `12` and **Y** to `-10`. Click **Apply**.
6. Check the position. Click **Save** in the main Edit Mode window. If you started from a preset, give the new layout a name.

![The two point grids and signed offsets below the native Player Frame settings in UIForever](alignment.png)

The portrait frame’s top-left corner now sits 12 UI units right of center and 10 below. Widen the window. That corner should follow the new center. UI units scale with the interface, so the distance in physical pixels can change.

## Keep an existing position

If you like the current placement, choose the two points and click **Keep position**. doteditmode calculates the offsets. Click **Apply** and **Save**. The frame stays where it was, but the new anchor determines how it responds to future screen sizes.

| Control | Effect |
| --- | --- |
| Frame point | Choose the part of the selected frame to attach. |
| Screen point | Choose the part of the screen it follows. |
| X and Y | Set the distance in UI units. Positive X moves right. Positive Y moves up. |
| Zero | Set both offsets to zero so the two points coincide. |
| Apply | Preview the change in Edit Mode. The button becomes available when a valid change exists. |
| Revert Changes | Use Blizzard’s button to undo unsaved edits to this frame, including other settings. |
| Reset To Default Position | Use Blizzard’s button to restore the default position. Save to keep that reset. |

![Native Revert Changes and Reset controls after doteditmode applies a preview in UIForever](applied.png)

For a minimap 20 units from the top-right screen corner, select top right in both grids. Enter `-20` for X and `-20` for Y.

## When the panel stays hidden

The first build supports **Player**, **Target**, **Focus**, **Minimap**, **Buffs** and **Debuffs**. Enable the relevant group in Edit Mode if its frame is hidden. Select one frame at a time.

- If the dialog sits near a screen edge, look above or beside it. Drag the native dialog to move both sections.
- Frames attached to other frames, managed groups, forced corners and frames with two anchors keep their native controls. To change an existing snap, first move the frame away with Edit Mode.
- If a new placement would cross the current screen edge, adjust the offsets or use **Keep position**. After a large resolution decrease, check the layout again. The add-on does not continuously reposition frames.
- Closing the dialog, switching layouts or entering combat discards unsubmitted input. No move runs on combat exit.
- In case of a rejected change, check the actual frame and use native **Revert Changes** before saving.

## Storage and installation

doteditmode has no saved variables, commands or dependency on another player add-on. Use the same saved layout on the characters or screens where you want the relationship. If you disable doteditmode, the relationship stays in that layout. Switch layouts or reset the position to undo a saved change.

## Verification

The screenshots show the installed add-on running in [UIForever](https://uiforever.com/app?flavor=forever). The [design record](../adr/0014-native-alignment.md) explains the calculation. The [original experiment](../research/edit-mode.md) documents the prototype.

For a live Forever check, start with a disposable layout. Test Save, Revert, Reset, layout switching, a reload and a full logout. Check a second UI scale and a wider display. Confirm that combat and protected buttons still work. Report the build, frame, scale, layout type and the first Lua error or blocked action.

### Development

From the repository root with mise activated, run `make build ADDON=doteditmode`. Use `make test ADDON=doteditmode` for Lua and `make functional ADDON=doteditmode` for the browser. Use `pnpm --filter doteditmode dev` to try the panel in Chromium or append `--smoke` to open it headlessly and exit.
