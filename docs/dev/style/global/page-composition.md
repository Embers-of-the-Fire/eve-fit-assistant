# Page composition

Scope: the multipurpose app. These rules describe the intended experience for
new and revised pages. Existing pages may still use an earlier layout.

Start with the user's task. **What must stay in view while the user moves
through the data?** Choose a [page archetype](./page-archetypes.md) from the
answer. The relationships below are invariants; the dimensions in
[EFA design tokens](./efa-tokens.md#page-composition-defaults) are defaults.

## Give each action and heading one owner

An anchor is the part of the interface that tells the user what the moving
content belongs to. Place actions beside the thing they affect.

| Scope | Anchor | Actions |
| --- | --- | --- |
| Application | Rail and destination header | Switch tools, search the active scope |
| Collection | Heading, path and result count | Create, import, filter or sort |
| Object | Name, classification and return path | Act on the object or follow a related link |
| View | Current tab or section | Switch perspectives, adjust this view |
| Content | Row label, value and unit | Inspect that value or act on that row |

In the [desktop shell](./desktop.md), **Item database** remains the destination
while **Rifter** identifies the selected object. For **Maximum velocity**, show
the return path to Rifter in the inspection area. On compact screens, use the
app bar for the current title and its leading control for Back. Give each
heading one place; avoid echoing it at the top of the body.

## Assign scrolling to the work

Bound the workspace to the space left by the shell and insets as the window
changes size. This example shows list-detail; each task can use a different
arrangement.

```text
Destination                Scoped search     App actions
+-------------------+  +--------------------------------+
| Context heading   |  | Region heading         Controls |
|-------------------|  |--------------------------------|
| Context body    ↕ |  | Working content              ↕ |
+-------------------+  +--------------------------------+
```

- Keep page identity and the controls needed to navigate the active region
  reachable while its body scrolls. A pinned heading can condense.
- Give two regions independent scrolling only when moving through one should
  preserve the user's place in the other. A tree and its results qualify.
  Several sections of one overview share a scroll position.
- Give each region one vertical scroll owner. Avoid a scrolling page wrapped
  around scrolling panels. A short body starts at the top and needs no scroll.
  Wheel input follows the pointer; keyboard scrolling follows focus.
- Use one continuous reading surface for a Document. Length alone does not
  turn a tool into a Document.
- Keep loading, empty and [error states](./errors.md) in the affected region
  when the rest of the page remains useful. Empty results must leave the
  controls that can change them accessible.

## Adapt without losing the task

Wide layouts show related regions together. Compact layouts expose the same
task through tabs, selectors or drill-down, with one main vertical scroll
surface visible at a time. Use the [window layout](./efa-tokens.md#choose-the-layout-first)
for navigation and the space inside the page for arranging its regions.

1. Reflow controls before clipping labels or separating values from units.
   On short windows, reduce unused space and condense supporting context
   before sacrificing the working area. Move secondary information into
   the body if pinned content would crowd it out.
2. When regions cannot coexist, show the active one and keep its siblings
   reachable. Resizing is not a navigation event.
3. Preserve the object, scope, query, filters, sort, active perspective and
   in-progress edits where applicable. Track the selected object or section
   rather than a column number or pixel offset. Restore the reading position
   and focus to the corresponding content when it still exists.

For review, follow one task into a child page and back. Resize while partway
through a long list, then reverse the resize. Check a short window, a 360
logical pixel width and [both languages](./language.md) at increased text size.
The user should still know where they are and be able to continue the task.
