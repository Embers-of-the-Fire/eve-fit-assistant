# Style principles

These guides describe the target for new and revised surfaces. Existing screens
may still follow earlier conventions. A design example illustrates a decision;
check the app for which features ship and where they are available.

## Multipurpose app

**One Material 3 language across window sizes.** Compact keeps its established
navigation. Desktop keeps the same destinations, actions and semantic colors
while making more of the current task visible at once. Workspace and every tool
share a shell. Pilots choose which work matters to them.

1. Read [EFA design tokens](./global/efa-tokens.md) for component roles and
   layout defaults. [Color System](../color.md) owns the palettes.
2. For desktop, read [Desktop shell](./global/desktop.md) for navigation, search,
   resizing, input and links to the official Material guidance.
3. Choose a [page archetype](./global/page-archetypes.md) by task. Use
   [page composition](./global/page-composition.md) to assign headings, actions
   and scrolling. Check the [feature guide](./func/index.md#app) for the page.

The guides give defaults. A departure should solve a specific task constraint,
such as keeping module names and quantities readable in a narrow pane. Retain
accessibility, localization, error handling and feature availability.

## Other surfaces

Use the [global vocabulary](./global/index.md) and [feature areas](./func/index.md)
for the surface in scope. The marketing site, discussion platform and legacy app
keep their own conventions. Shared assets and domain meanings can travel across
surfaces; the desktop shell belongs to the multipurpose app.
