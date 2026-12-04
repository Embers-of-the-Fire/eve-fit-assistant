# Error presentation

Use the central [Error Registry](../../error-registry.md) for expected cross-component and
user-documented failures.

- Resolve content by ErrorID, never by a server message or tag. Tags belong in the
  technical-details area, not in the primary user message.
- Allocate IDs centrally by origin: a failure with an essentially different origin or call graph
  gets its own ID even when the user-facing meaning matches, and 1000/1001 are reused only for
  actual unexpected or network-unavailable failures. Numeric ID groups are origin aids, never
  dispatch mechanisms.
- Errno is uppercase `E` plus the unpadded decimal ErrorID, such as `E1000` or `E12002`. Obtain
  it from `formatErrno` (Dart/TypeScript) or `format_errno` (Rust); never hand-format or pad it.
- Say what happened and what the user can do next. Use the registry's bilingual title and
  plain-text short description; do not copy its Markdown manual body into compact UI.
- Choose the smallest suitable surface: field text for correction, snackbar for completed or
  transient actions, inline banner for retryable work, full-page state for blocked content,
  and dialog only for blocking decisions. The same ErrorID may use different placements.
- Keep recovery actions contextual. Retry is shown only when the caller provides a working
  retry operation. Full manual guidance belongs under the generated `reference/errors/<id>`
  entry.
- Use `AppErrorView` in Flutter and `ErrorNotice` in the platform site for full registered-error
  presentations. Every non-dialog inline display must instead build its message with
  `formatInlineError`: `[E12002] Foo bar: baz`. This includes field errors, inline banners, and
  compact notices. Never render the resolved short content alone or concatenate the prefix by
  hand. Unknown IDs retain their original errno and use fallback text.
- Dialogs and full-page/panel states keep the ErrorID in technical details rather than requiring
  an inline prefix. Existing unregistered legacy messages may remain until migration; new
  expected user-facing failures must use the registry instead of adding non-errno output.
- Pair semantic color with icon and text. Use `colorScheme.error` in the app and
  `console-danger` in the platform site; do not introduce another error palette.
- Technical details expose the numeric ID, tag, declared safe attributes, and central manual ID.
  Raw exceptions, stack traces, and undeclared server fields stay in logs.
- Unknown IDs must render the generic fallback without hiding the original numeric ID or
  crashing the interface.
