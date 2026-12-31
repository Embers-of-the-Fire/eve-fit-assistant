# EVE Fit Assistant App

Scope: the Flutter application, its Rust FRB bridge (`rust/`), the `efa-chat` Rust crate
(`rust/lib/efa-chat/`), and the cargokit wrapper (`rust_builder/`).

## Hard Constraints

- Paths in repository docs written as `lib/...`, `test/...`, `rust/...`, `l10n/...`, or
  `web/...` are relative to this directory unless stated otherwise.
- Treat `rust_builder/` as Flutter plugin/cargokit glue, not as the main Rust source tree.
- Do not hand-edit generated outputs: `lib/native/`, `lib/data/l10n/`, `*.g.dart`, and
  `*.freezed.dart`.
- Route, Riverpod, freezed, JSON-model, and annotation changes require the matching Dart
  generator; localization changes require `./x generate l10n`.
- Mixed Dart+Rust changes must also pass the repository-wide `./x lint`.

## UI Presentation Ownership

- For multipurpose UI, start at the [style index](../../docs/dev/style/index.md),
  then read [EFA design tokens](../../docs/dev/style/global/efa-tokens.md) and the
  relevant [feature guide](../../docs/dev/style/func/index.md#app). Use Material 3
  on both layouts. Preserve the established compact navigation and gestures.
- On desktop, follow the [desktop shell](../../docs/dev/style/global/desktop.md).
  Keep navigation, tool identity and scoped search stable across destinations.
  Adapt panes to their contents. The current Console frame, fixed splits and
  mobile route pushes do not prescribe the desktop layout.
- [Workspace](../../docs/dev/style/func/app/workspace.md) belongs to all tools.
  Respect availability gates across navigation, search, pins and activity. Keep
  fit creation and import in Fitting.
- Review desktop changes with [the desktop checklist](../../docs/dev/style/global/desktop.md#review).
  Design examples describe target behavior. Keep feature, routing and storage
  changes within the requested scope.
- Build new UI features in `lib/presentations/multipurpose/` by default. Keep
  `lib/presentations/legacy/` stable for existing users and compatibility fixes.
- Share a page only while both layouts need the same behavior. **At the first
  divergence**, move the existing implementation into `legacy/` and implement the
  new workflow in `multipurpose/`. Wire each shell or route to its own page in
  the same change. For example, a multipurpose-only fit list action is the point
  to split `FitListPage`, not to add a layout flag to it.
- Keep business logic, storage, and reusable widgets shared. Neither presentation
  may import the other. Keep presentation selection in `lib/pages/view.dart` and
  `lib/pages/router.dart`, out of feature pages and shared components.
- Add regression coverage for both layouts and run `flutter test test/presentations/`
  from the app directory to check navigation and dependency boundaries.

## Error Output

- Follow [Error Registry](../../docs/dev/error-registry.md) and
  [error presentation](../../docs/dev/style/global/errors.md). New expected user-facing
  failures must use a registered `ErrorInfo`, not a new unregistered message.
- Every non-dialog inline display of a registered error must call `formatInlineError` and show
  `[E<id>] <localized short>` with the unpadded decimal ID. Do not render `.short` directly or
  build `[E...]` manually. Dialogs and full-page/panel states use `AppErrorView` details.

## Docs

- Storage and data flow: [docs/dev/app-storage.md](../../docs/dev/app-storage.md)
- Style and color: [docs/dev/style/index.md](../../docs/dev/style/index.md), [docs/dev/color.md](../../docs/dev/color.md)
- Engineering conventions (FRB API shape): [docs/dev/engineering-conventions.md](../../docs/dev/engineering-conventions.md)
- Fit deep links and sharing: [docs/dev/app-links.md](../../docs/dev/app-links.md)
- AI chat: [docs/dev/efa-chat.md](../../docs/dev/efa-chat.md)
- Developer mode: [docs/dev/developer-mode.md](../../docs/dev/developer-mode.md)
- Environment: [docs/dev/setup-and-config.md](../../docs/dev/setup-and-config.md)
- Builds and tests: [docs/dev/build-and-test.md](../../docs/dev/build-and-test.md)
- Validation: per-language format/analyze/test via melos, `./x generate ...`, `./x lint`.
