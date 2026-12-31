# Desktop shell

Scope: the multipurpose app. Start with the same frame for Workspace and an
open tool. A pilot looking up a hull should be able to check its price and
return to the same hull without reopening the tool catalog.

```text
EFA             Item database          Search items            Data   Account
Workspace       ┌────────────────┐  ┌───────────────────────────────────────┐
Tools           │ Ships       8  │  │ Rifter                    View fit   │
  Fitting       │ Filters        │  │ Minmatar · Frigate · Tech I          │
› Item database │                │  │ High 3     Mid 3     Low 4     Rig 3 │
  Market center │ Incursus       │  │                                       │
  Star map      │ Merlin         │  │ Traits    Attributes    Skills       │
  AI assistant  │ › Rifter       │  │           ──────────                 │
                │ Slasher        │  │ Navigation             Fitting       │
Community       │                │  │ Defense                              │
Settings        └────────────────┘  └───────────────────────────────────────┘
```

This example shows available tools and a restored Attributes view. The shell
owns the rail and header. Each destination owns the area below the header.
Keep the same inset, surface hierarchy, typography and selected state as the
pilot moves between a feed, a map and a dense list.

## Navigation and history

- Put **Workspace** first. Give available tools equal prominence and direct
  access. Keep Community and Settings separate near the foot of the rail.
  On short windows let the rail scroll so all destinations remain reachable.
- Use an expanded rail with icons and labels when the work fits. Collapse to
  a narrow rail with short labels before taking space away from the task.
  Keep the selected destination identifiable in both states. Provide a
  menu button to expand or collapse; a temporary drawer can cover constrained
  content while choosing a destination.
- Switching tools changes the destination inside the shell. Selecting a row
  updates its detail pane. Avoid stacking a new full-window scaffold with a
  duplicate toolbar for each selection. Routing remains an implementation
  choice; keep existing deep links and platform Back behavior usable.
- Remember each tool's own scope, filters, selection, tab, scroll position and
  draft while switching tools. A direct link or pin selects its named target.
  If remembered filters hide that target, reveal it and retain a way back to
  the previous collection.
- Back dismisses an open menu or dialog first. Returning from an inspection
  restores the invoking object, row and focus, including across tools. For
  example, **View hull** from a fit opens Item database on that hull; Back
  returns to the fit. Merely changing a local tab or resizing adds no step.

## Header and actions

Use one destination title. Keep a bounded search field in a predictable
position when search is useful. Its label names the scope: **Search workspace**,
**Search fits and hulls**, **Search conversations**. Changing destinations
restores that destination's query. Show filters and counts beside the results
they affect. Keep available status and account actions at the trailing edge.
When width is tight, move secondary actions into a menu before clipping the title.

Put **New fit** and **Import** with the fits collection, **Manage pins** with
Pinned, and **View item** with the quote. Keep the most useful action visible.
Use an anchored menu for occasional commands, a supporting pane for reference
while working and a dialog for a decision that blocks progress. Reserve mobile
bottom sheets for the compact flow.

## Adapt to the task

1. Allocate space for the header, navigation and insets. Measure what remains
   with the current language and text scale.
2. Choose the [task layout](./page-archetypes.md). Give the primary work the
   flexible area. Constrain lists, controls and reading widths individually.
3. When space runs short, wrap a toolbar, condense the rail or move secondary
   content behind a selector. Keep the selected detail and a way to reopen
   its list. Never make a pilot start over to reach a hidden sibling.
4. When space grows, restore context that saves a step. A map can keep its
   route visible. A fit can show adjacent slot groups. A manual can stay a
   single readable column. Crossing 1600 logical pixels alone changes neither
   the task nor the number of panes.

See [layout defaults](./efa-tokens.md#page-composition-defaults) for starting
sizes and [scrolling](./page-composition.md#assign-scrolling-to-the-work) for
which regions move together.

## Input

- One click selects and shows detail. Expose secondary actions in a visible
  menu; right-click can open the same commands. Give drag, hover, long press,
  pinch and wheel gestures a discoverable control alternative.
- Keep keyboard order predictable: navigation, header, collection, detail.
  Support arrow movement within composite controls, Enter or Space as
  appropriate, and Escape to dismiss transient UI. Return focus to the opener.
  Show shortcuts where useful. A search shortcut such as `/` must leave text
  fields, input methods and modal interactions alone.
- Distinguish hover, keyboard focus, pressed and selected states. A selected
  row stays selected as the pointer moves away. Use a visible focus indicator,
  accessible names and tooltips for icon-only actions. Allow touch on desktop.

## Review

- Walk Workspace → tool → object → related tool → Back. Check the rail,
  title, query, action owner and restored selection at every step.
- Try an empty Workspace and a pilot who only uses the market and map.
  Check gated tools, stale data, unavailable targets and no search matches.
- Resize mid-task with a draft or a long list. Try a narrow desktop window,
  a short laptop and a large monitor (e.g. 1024 × 768, 1440 × 900 and
  1920 × 1080). These are test cases. Also verify compact at 360 wide.
- Check dark and light themes, zh/en, increased text scale, reduced motion,
  keyboard-only operation and pointer and touch alternatives. Include long
  item names, large ISK values and a chart or map with a text equivalent.

## Material 3 references

Google's [Design for desktop](https://m3.material.io/foundations/desktop/overview)
explains how to use extra space for concurrent work. Use the official guidance
alongside the EFA decisions above:

- [Layout](https://m3.material.io/foundations/desktop/layout): feed, list-detail,
  supporting panes and limits on single-pane width.
- [Components](https://m3.material.io/foundations/desktop/components): navigation
  rails, menus, side sheets and bounded controls.
- [Interaction](https://m3.material.io/foundations/desktop/interaction): keyboard,
  pointer and touch access to the same commands.
