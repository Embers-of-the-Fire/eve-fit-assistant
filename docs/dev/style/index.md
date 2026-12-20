# Style principles

Cross-product styling principles for EVE Fit Assistant — the app (all platforms) and the
sites (`site/`). These are platform-agnostic: they describe _what_ the design is, not how
any specific framework implements it. When the app and a site disagree, align the new work
with the closest existing surface instead of inventing a third look.

Read this map, then open only the leaf for the surface you are changing. These are
judgment rules, not hard constraints.

For the multipurpose app, start with [EFA design tokens](./global/efa-tokens.md).
Use **Material 3 on compact layouts** and **EFA Console on wide layouts**. Both
share the same semantic palette. Choose the layout before applying typography,
shape or density guidance.

- [Global vocabulary](./global/index.md) — reusable across more than one place.
- [Feature areas](./func/index.md) — one place per leaf.

"Global" does not mean every platform. A global file may be app-only or site-only when
more than one place on that platform reuses it.
