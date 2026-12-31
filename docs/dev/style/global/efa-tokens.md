# EFA design tokens

Scope: the multipurpose app. Use Material 3 components and the app theme at
every width. These are design roles and starting measurements in logical
pixels. Type sizes scale with the user's text settings. Resolve colors through
the [app palette](../../color.md#multipurpose-material-3-target).

## Choose the layout first

Available window space determines navigation. Available **pane** space
determines the arrangement inside a tool. A wide window can contain a narrow
inspector. Changing the arrangement keeps the same type roles, icons, color
meanings and actions.

**Compact.** Preserve the existing Material 3 experience:

- Use the shared [Layout](../../../../apps/eve-fit-assistant/lib/components/layout.dart)
  and `Scaffold` for app bar, insets, bottom navigation and floating actions.
  Keep one app bar title. Use `surfaceContainerLow` at rest and
  `surfaceContainer` when content scrolls under it. For vertical lists inside
  a horizontal `PageView`, pass `Layout.pageScroll`.
- Let `AppBar`, `SearchBar`, `ListTile` and `FloatingActionButton` inherit
  theme defaults. Use `labelLarge` for section labels, whitespace between
  groups, a supporting line where useful and at least 48 × 48 touch targets.
- Keep Workspace, Community and Settings in the fixed bottom bar. Fitting
  retains swipe and bottom navigation between Fits and Characters, Import
  in the app bar and the centered circular Create action in the notch.
  Workspace has no notch. Keep the existing accent icon and label selection
  without a pill. Animate destination changes unless reduced motion is enabled.
  Contextual choices may use bottom sheets.

**Desktop.** Use the [persistent shell](./desktop.md) with a tonal navigation
indicator and task-specific panes. Density comes from concise rows, aligned
numbers and related information visible together. Keep controls comfortable
for the available inputs.

## Page composition defaults

| Role | Desktop starting point | Adaptation |
| --- | --- | --- |
| Shell | Header 80 high, outer gutter 16, pane gap 12 | Try a 68-high header on short windows |
| Rail | 228–272 expanded, about 92 collapsed | Leave room for translated labels; collapse before crowding the task |
| Pane | 20–38 padding, 24 corner radius | Reduce padding before losing useful context |
| Search | 46 high, up to 540 wide, fully rounded | Keep it scoped and bounded; condense when necessary |
| Collection | About 300–440 wide beside flexible detail | Size for names and supporting values; use a selector when constrained |
| Reading | About 790–900 maximum for conversations and preferences | Center the text within the available pane |
| Workspace | Up to three preview cards across with 16 gaps in the example | Fit cards to content; use compact rows when previews crowd labels |
| Data | 42–48 single-line rows, 60–72 with supporting text | Wrap long values and grow rows; preserve hit areas |

Use a 4-unit spacing rhythm with 8–12 between related controls, 16–24 between
groups and about 32 between major feed sections. Treat these as defaults for
composition. There is no universal page width, split ratio or column count.

## Type and icons

Use the Material text theme with a legible sans family and appropriate
Chinese fallback. Prefer localized sentence case. Tabular figures help
pilots compare prices, resource usage and damage across rows.

| Role | Size / line height | Weight | Example |
| --- | --- | --- | --- |
| Headline medium | 28 / 36 | Regular | Destination or selected object's name |
| Title large | 22 / 28 | Regular | Pinned, Fits, Discussions |
| Title medium | 16 / 24 | Medium | Slot group, row name |
| Body medium | 14 / 20 | Regular | Table cell, description |
| Label large | 14 / 20 | Medium | Action, tab, navigation |
| Supporting text | 12–14 / 16–20 | Regular | Region, unit, timestamp |
| Metric | 20–26 / 28–32 | Regular | Damage, effective HP, lowest sell |

Use one Material icon family for controls, typically 20–24, or 18 for
supporting icons. Keep glyph and hit area separate. Use a recognizable EVE
thumbnail for an object and a tool glyph for cross-tool activity. Keep the
name visible if artwork is missing.

## Surfaces and controls

- Use the shell canvas behind rail and header. Place each independent pane
  on a tonal surface. A raised tone groups a metric strip, pin or composer.
  Let rows share the pane. Use inset hairlines only where they aid scanning.
- Use about 18–20 radius for grouped previews, 12–14 for row selection and
  thumbnails, 8–12 for filter chips and full rounding for search, navigation
  indicators and action buttons. Use circular icon buttons for single actions.
- Use a filled primary action for the current task, tonal buttons for related
  actions and text or icon buttons for low-emphasis commands. Mark selected
  filters with a check, active tabs with an indicator and selected rows with
  a persistent fill. Keep [keyboard focus](./desktop.md#input) distinct.
- Attach units to values, align comparable columns and pair bars with numbers.
  A positive change in a cost can be unfavorable. Label the direction and
  explain the consequence separately.

## Current Flutter implementation

[EfaTokens.of](../../../../apps/eve-fit-assistant/lib/components/efa_tokens.dart)
currently resolves `wide` at 900 logical pixels. `ConsoleContentFrame` in
[layout.dart](../../../../apps/eve-fit-assistant/lib/components/layout.dart)
uses the existing 90% / 1100 content rule. The
[current palette](../../color.md#multipurpose-console-tokens) records those
theme values. These facts help maintain existing screens. For new desktop
designs use the task and available space above. Keep shared layout decisions
centralized and avoid duplicating breakpoint calculations in features.
