# Error presentation

Use the central [Error Registry](../../error-registry.md) for expected cross-component and
user-documented failures.

- Resolve content by ErrorID, never by a server message or tag. Tags and IDs belong in the
  technical-details area, not in the primary user message.
- Say what happened and what the user can do next. Use the registry's bilingual title and
  plain-text short description; do not copy its Markdown manual body into compact UI.
- Choose the smallest suitable surface: field text for correction, snackbar for completed or
  transient actions, inline banner for retryable work, full-page state for blocked content,
  and dialog only for blocking decisions. The same ErrorID may use different placements.
- Keep recovery actions contextual. Retry is shown only when the caller provides a working
  retry operation. Full manual guidance belongs under the generated `reference/errors/<id>`
  entry.
- Use `AppErrorView` in Flutter and `ErrorNotice` in the platform site for full registered-error
  presentations. Compact forms may resolve the short content directly.
- Pair semantic color with icon and text. Use `colorScheme.error` in the app and
  `console-danger` in the platform site; do not introduce another error palette.
- Technical details expose the numeric ID, tag, declared safe attributes, and central manual ID.
  Raw exceptions, stack traces, and undeclared server fields stay in logs.
- Unknown IDs must render the generic fallback without hiding the original numeric ID or
  crashing the interface.
