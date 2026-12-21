# EFA design tokens

Scope: the multipurpose app. These are design references, not Dart identifiers.
Use existing theme roles and shared components first. Keep color values in the
[Console token mapping](../../color.md#multipurpose-console-tokens).

## Choose the layout first

Use available window width, including split-screen and resized desktop windows.
[EfaTokens.of](../../../../apps/eve-fit-assistant/lib/components/efa_tokens.dart) switches
to wide at 900 logical pixels. This rule takes precedence over the general shape and
typography guidance. Both layouts use the global Material color scheme, localized
labels, domain semantics and the same feature availability rules.

Use the shared [Layout](../../../../apps/eve-fit-assistant/lib/components/layout.dart)
on both sizes. Give `Scaffold` ownership of the app bar, insets, bottom navigation
and floating actions. Prefer Flutter Material components to custom controls.
The top bar uses `surfaceContainerLow` at rest and `surfaceContainer` when content
scrolls under it. For a vertical list inside a horizontal `PageView`, pass
`Layout.pageScroll` so horizontal swipes do not trigger the elevated state.

**Compact: Material 3 first.** Let `AppBar`, `SearchBar`, `ListTile`
and `FloatingActionButton` inherit their shape, typography, sizing and
interaction states. Use one app bar title, without a second heading or introductory
subtitle below it. Keep section labels in localized case using `TextTheme.labelLarge`.
Group rows with whitespace rather than outlines, icon boxes or nested panels.
Use a supporting line when it helps distinguish tools.

Fitting follows the legacy navigation pattern: swipe or use bottom destinations
to switch between Fits and Characters. The title follows the active page. Keep
Import visible in the app bar and dock the circular Create FAB in the center
notch. Workspace, Fitting and legacy navigation share a fixed `BottomNavigationBar`
with an accent icon and label only on the selected destination. Omit the notch on
Workspace. Do not add a pill indicator.
Animate page changes even across nonadjacent destinations unless reduced motion
is enabled. Use bottom sheets for contextual choices when appropriate.

**Wide: EFA Console first.** Use a persistent grouped `NavigationDrawer`, aligned panels and explicit
toolbar actions. Fitting shows the list and characters side by side in a centered
60:40 split. Workspace groups use equal columns. Preserve the selected destination,
search query and active tab when resizing.

## Workspace hierarchy

EFA is a toolkit for pilots. Use **EFA** in the shell. Give utilities the same row
weight, icon treatment and access depth. A fitting action belongs in Fitting.
Reserve workspace emphasis for a user's current task, regardless of tool.

- **Ships & pilots:** Fitting, Skills.
- **Production & trade:** Industry, Pricing.
- **New Eden:** Item database, Star map.
- **Recent activity:** user work across tools, ordered by recency.

These groups illustrate placement, not feature availability. Show available tools only.
Keep Community & Help and Settings separate from tools. Search should cover all
visible groups. Link related tasks in context, for example from a production estimate
to regional prices or required skills.

## Foundations

Dimensions are logical pixels; type sizes are scalable. Console measurements below
are for wide screens. Padding pairs use vertical × horizontal. Keep touch targets at
least 48 × 48 on phones; let rows grow for wrapping and text scaling.

- `space` scale: 4, 6, 8, 10, 12, 14, 16, 18, 20, 24, 26, 30, 36.
- `space.inline` 6; `space.rowGap` 12; `space.panelGap` 16;
  `space.section` 30. Separate related rows with `border.subtle` at 1.
- `radius.control` 6; `radius.icon` and `radius.search` 7; `radius.panel` 9.
- `icon.default` 20; `icon.tool` 22; `icon.well` 39 square.
- Use [motion](./motion.md) for transitions and reduced motion. No ambient animation
  on tools or data.

## Wide typography

Use the platform sans family, with tabular figures for quantities. Use a monospace
face for short group labels where supported. Preserve native Chinese casing and
check [both languages](./language.md) at increased text size.

| Token          | Size | Weight | Use                                           |
| -------------- | ---- | ------ | --------------------------------------------- |
| `type.page`    | 28   | 700    | Page title, tight tracking                    |
| `type.section` | 17   | 700    | Related tools and subsections                 |
| `type.group`   | 11   | 600    | Short uppercase labels, 1.3 tracking in Latin |
| `type.row`     | 14   | 600    | Tool or object name                           |
| `type.body`    | 14   | 400    | Controls, data rows and body                  |
| `type.support` | 13   | 400    | Descriptions, units and timestamps            |
| `type.metric`  | 24   | 600    | Key figures with visible units                |

Use 1.25 line height for page titles, 1.5 for body and 1.6 for group labels.

## Layout and components

| Token                     | Compact phone                              | Wide desktop                                   |
| ------------------------- | ------------------------------------------ | ---------------------------------------------- |
| `layout.content`          | Single column, full-width lists            | Centered 90% of available width, max 1100 by default          |
| `layout.topInset`         | Component spacing                          | 36                                             |
| `navigation.headerHeight` | AppBar default                             | AppBar default                                 |
| `navigation.primary`      | Bottom bar: Workspace, Community, Settings | 214-wide persistent drawer with grouped tools  |
| `search.placement`        | SearchBar with 16 horizontal inset         | Beside title, min width 290                    |
| `panel.padding`           | No enclosing panel                         | 18 × 20                                        |
| `row.minHeight`           | ListTile default                           | 60                                             |
| `row.padding`             | ListTile default                           | 14 × 0                                         |

Use available width, not device type. Collapse columns and move search below the
title before labels or values clip. Check at 360 logical pixels and with larger type.
Keep navigation reachable while content scrolls.

Use [ConsoleContentFrame](../../../../apps/eve-fit-assistant/lib/components/layout.dart)
for the wide `layout.content` container. It owns the gutter calculation, applies the
90%/1100 rule only on wide layouts, and accepts a feature-specific maximum width when
needed. Do not duplicate page gutter calculations in feature pages.

Align wide page headings and outer panel borders with `layout.content`. Use
`panel.padding` inside panels rather than adding another horizontal inset around the
page body.

### Page composition defaults

Use these starting values for [Explorers and Inspectors](./page-archetypes.md).
Adjust them to fit the content, language and text scale. The 900 logical pixel
window breakpoint still determines the app layout. A rail changing to tabs
within a wide page does not switch the app to compact styling.

| Role | Compact | Wide |
| --- | --- | --- |
| Object identity | One app bar title | 56 square icon when available, `type.page` name and `type.support` context |
| Explorer scope | Selector or drill-down | 264 wide tree beside flexible results |
| Inspector overview | First tab or leading section | 32% of the frame; examination takes the remainder after `space.panelGap` |
| Inspector perspectives | Material tabs | 146 wide rail inside examination; use tabs when constrained |

The rail is part of the examination width. Try horizontal tabs below 1100
logical pixels of window width, or sooner if the available panel width cannot
fit both the labels and the data. This is a fit check, not another app breakpoint.

### Surface treatments

- **Wide tool group:** one `surface.panel` with a subtle outline. Use `type.group` in
  `accent.primary`; place `type.row` over `type.support` beside a `surface.icon`
  well. Make the whole row actionable. Avoid a separate card for every tool.
- **Wide selection:** use `surface.selected` with an accent icon and label. Distinguish
  hover, keyboard focus and selection. Use `text.secondary` for supporting text.
- **Data:** align values to the right, group comparable metrics, keep units attached
  and label favorable or adverse changes explicitly. Let metrics wrap or stack.

When introducing a reusable role, document its meaning and both layout values here.
Register new colors in [Color System](../../color.md) first.
