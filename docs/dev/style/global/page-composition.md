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
| Application | Destination or return path | Switch tools, go back |
| Page | Tool name or object identity | Search the tool, act on the whole object |
| Region | Current scope, selected perspective or collection heading | Filter or sort results, switch perspectives |
| Content | Row label, value and unit | Inspect that value or act on that row |

On a wide pushed page, the top bar can identify the return destination while
the page heading names the current object. For example, **Rifter** is the way
back from **Maximum velocity**. Do not repeat the same title in both places.
On compact screens, use the app bar for the current title and its leading
control for Back. Keep supporting context subordinate to the title.

## Assign scrolling to the work

Wide tools use the space left by the shell, insets and page heading. Bound the
workspace to that space as the window changes size. Never assume a particular
screen height.

```text
Return path
Page identity                                Page actions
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
for the visual style and the space inside the page for arranging its regions.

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
