# Color System

Canonical color guidance for all EVE Fit Assistant surfaces. The general design principles
live in [style principles](./style/index.md); this file is the authority on **which palette
a surface uses** and on concrete palette values.

## Two Families

The product deliberately runs **two color families**. Picking a family is the first design
decision for any new surface; never blend the two accent systems within one surface.

### Brand family — "New Eden" (gold / cyan)

For **brand-facing, marketing, and presentation surfaces** — surfaces whose job is to
represent the project to the outside world.

- **Used by:** the homepage (`site/home`) and any future brand page (landing, announcement
  banners, promotional material).
- **Mood:** cinematic deep-space console; luminous, atmospheric, glow accents allowed on
  hero/branding elements.
- **Reference values** (as deployed in `site/home`):

| Token | Value | Role |
| ----- | ----- | ---- |
| `bg` | `#05080f` | page background |
| `surface` | `#0a1020` | cards, panels |
| `surface-alt` | `#0f162a` | hover / nested surfaces |
| `border` | `#1a2744` | hairline separators |
| `border-accent` | `#2a3f6a` | emphasized borders, divider gradients |
| `gold` | `#c8a951` | **primary accent** — brand, primary actions, active states |
| `gold-dim` | `#8a6d2b` | subdued gold |
| `gold-glow` | `#3d3115` | ambient glow washes |
| `cyan` | `#00e5ff` | **secondary accent** — gradient partners, links, hover highlights |
| `cyan-dim` | `#0a2a3a` | ambient cyan washes |
| `text` | `#cdd4de` | primary text |
| `text-dim` | `#9ca3af` | secondary text |
| `text-muted` | `#6b7280` | captions, metadata |
| `red` | `#d32f2f` | danger |

### Workload family — "Console" (cyan-blue / teal)

For **workload platforms** where pilots use tools, compare data and discuss fits.
“Console” names this color family. The multipurpose app uses Material 3 for
components and layout at every window size.

- **Used by:** the app (all native/web targets) and the discussion platform
  (`site/platform`, which also hosts the fit-share landing page). New workload surfaces
  must adopt this family rather than inventing a new one.
- **Mood:** calm, readable and information-dense. Let ships, maps and charts supply
  visual interest. The discussion site's own borders and typography stay site-specific.
- **Base values** — the Material 3 tonal-spot dark scheme derives from seed `#0a1a2a`.
  For the multipurpose app, distinguish the [design target](#multipurpose-material-3-target)
  from the [current Flutter overrides](#multipurpose-console-tokens).
  The legacy named constants (`primaryBlue` `#30b2e6`, `deepBlue` `#0c1213`,
  `terminalText` `#e0f4ff`, …) still exist in `lib/constant/colors.dart` but are not what
  the app renders with; do not use them for new surfaces.

| Token | Value | Role |
| ----- | ----- | ---- |
| `surface` | `#101418` | page background, base surfaces |
| `surfaceContainerLowest` | `#0b0e13` | inset wells (code blocks) |
| `surfaceContainerLow` | `#191c20` | cards, panels, topbars |
| `surfaceContainerHigh` | `#272a2f` | hover / nested surfaces |
| `surfaceContainerHighest` | `#32353a` | progress/bar tracks |
| `primary` | `#9fcafc` | **primary accent** — primary actions, active states |
| `onPrimary` | `#003257` | text/icons on `primary` fills |
| `primaryContainer` | `#174974` | subdued accent fills |
| `onPrimaryContainer` | `#d1e4ff` | **secondary accent** — highlights, links, hover emphasis |
| `outlineVariant` | `#42474e` | hairline separators, frame borders |
| `outline` | `#8d9199` | captions, metadata |
| `onSurface` | `#e1e2e8` | primary text |
| `onSurfaceVariant` | `#c3c7cf` | secondary text |

### Multipurpose Material 3 target

Design references for the [multipurpose app](./style/global/efa-tokens.md).
Keep the same role meanings in Workspace and inner pages. Use shared theme
roles for standard widgets; these pairs guide the theme, not local widget
overrides. The dark scheme is the primary reference.

| Role | Dark | Light | Use |
| --- | --- | --- | --- |
| Canvas | `#101419` | `#eef3fb` | Background, desktop header and rail |
| Pane | `#1a1f25` | `#ffffff` | Main reading and working surfaces |
| Raised container | `#242b33` | `#eff3f9` | Search, pin captions, metric strips and composer |
| Highest container | `#303842` | `#e2e8f2` | Tracks and nested controls |
| On surface | `#e5e9ef` | `#171d25` | Titles, values and body |
| On surface variant | `#b4bfcf` | `#485669` | Secondary labels and inactive navigation |
| Muted text | `#9ba8b9` | `#566476` | Timestamps, units and metadata |
| Primary | `#a3ccff` | `#1d609f` | Filled actions, active tabs and focus |
| On primary | `#003258` | `#ffffff` | Text and icons on primary fills |
| Selection container | `#2b425b` | `#d5e6ff` | Selected rail destination, row or filter |
| On selection | `#d7e9ff` | `#0b345b` | Text and icons on selected fills |
| Divider | `#353e49` | `#dce2ec` | Decorative separation within lists and tables |
| Positive foreground | `#82d9bb` | `#106c56` | Favorable outcome with a label |

Separate adjacent panes with a gutter and a change of tone. Keep dividers
subtle. For required control boundaries and keyboard focus use a contrasting
outline. Apply Material state layers for hover and press without obscuring
selection. Verify the actual foreground/background pair, especially text over
artwork, status symbols, chart labels and disabled controls.

Workspace activity may use muted, tool-specific icon backgrounds. The glyph
and label identify the tool even in monochrome. Reserve status colors for
status. A map's security key and a resistance chart's damage types retain
their domain meanings. Include labels, values or a legend.

### Multipurpose Console tokens

Current implementation reference for maintaining existing Flutter screens.
[EfaTokens](../../apps/eve-fit-assistant/lib/components/efa_tokens.dart) supplies
these dark values and their light counterparts. The right column gives the
closest Material equivalents. Use the target above when planning a redesign.

| Semantic token | Dark reference | Theme role or derivation |
| --- | --- | --- |
| `surface.canvas` | `#10151b` | `surface` |
| `surface.navigation` | `#131a22` | `surfaceContainerLow` |
| `surface.panel` | `#171e26` | `surfaceContainer` |
| `surface.icon` | `#233346` | `primaryContainer` toned toward panel |
| `surface.selected` | `#22354a` | `primaryContainer` |
| `surface.hover` | `#283d53` | Primary state layer over panel |
| `border.subtle` | `#2a3541` | `outlineVariant` |
| `border.control` | `#34404d` | `outline` for control boundaries |
| `text.primary` | `#e6eef7` | `onSurface` |
| `text.secondary` | `#9cabbc` | `onSurfaceVariant` |
| `text.navigation` | `#bac8d7` | `onSurfaceVariant` |
| `accent.primary` | `#9fcafc` | `primary` |
| `text.positive` | `#7edabb` | Readable foreground for success on dark panels |

Use `text.positive` for a favorable result, not every increase. Pair it with a sign
or label. Keep shared status meanings below. Subtle borders are decorative; use a
distinct focus indicator and visible labels for interactive controls.

### Semantic colors (shared, family-independent)

Semantic hues are fixed by **meaning** and stay constant across both families and all
themes. Never reuse these hues decoratively.

| Meaning | Hue | App reference |
| ------- | --- | ------------- |
| Success / active | green | `colorStatusActive` `#2e7d32` |
| Warning / limited | amber | `colorSkillAlphaLimited` `#fbc02d` |
| Danger / overload / destructive | red | `colorStatusOverload` `#ef5350`, `colorActionDelete` `#fe4a49` |
| Online-but-neutral / disabled | gray | `colorStatusOnline` `#bdbdbd`, `colorStatusPassive` `#2d2d2d` |

## Design Principles

These color-specific judgment rules apply across both families. Palette selection is
covered by the rules below; concrete values live in the family tables above.

- **Pick by role.** Choose colors by role (primary accent, surface, border, text hierarchy,
  semantic status), not by appearance; keep each role consistent across a surface.
- **Low-noise backgrounds.** Use small steps between surface tones. Keep the
  blue-gray character in dark and light schemes.
- **Restrained glow.** Glow, shimmer, and neon effects are accents, not ambience. A screen
  should have at most one or two glowing elements at a time.
- **Contrast over decoration.** Text must remain readable against its surface; dim and
  muted text exist for hierarchy, not for hiding required information.
- **Elevation.** In the app, use tonal separation for resting panes and reserve
  shadows for overlapping surfaces such as menus. Site panels may use subtle borders.

## Rules

1. **Classify the surface first.** Brand-facing → Brand family. User-work surface →
   Workload family. If a surface does both (e.g. an in-app announcement view), it is a
   workload surface; brand styling may appear only in embedded brand assets (logo,
   banners), not in the surface's own palette.
2. **One accent system per surface.** Gold and cyan-blue never mix on the same screen.
   Within a surface, the family's primary accent marks the single most important action;
   if two things are glowing, one of them is wrong.
3. **Cross-links may switch families.** Navigating from the homepage to the app, share, or
   discussion platform *is* a visible palette switch — that is intentional product
   differentiation, not inconsistency.
4. **Dark-first in both families.** Both palettes are designed dark-first; light variants
   are secondary and must preserve the family's accent identity.
5. **New tokens join a family.** When a new color is genuinely needed, add it to the
   matching family table here before using it, following the existing naming (role-based,
   not appearance-based where possible).
