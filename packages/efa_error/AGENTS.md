# EFA Error Registry

Scope: `packages/efa_error/` and the source registry in `docs/errors/`.

- `docs/errors/<slug>/spec.yaml` plus `content.en.md` and `content.zh.md` are the
  source of truth. Never edit `*.generated.*` outputs by hand.
- Numeric IDs are the sole identity and must be unique. Tags are metadata only;
  duplicate tags are valid and must never cause deduplication.
- Keep the Dart and TypeScript runtimes framework-independent.
- Errno is `E` plus the unpadded decimal ErrorID. `formatErrno`/`format_errno` own that
  conversion; feature code must never hand-format or pad errno.
- Dart and TypeScript `formatInlineError` own the mandatory `[E<id>] <localized short>` shape
  for non-dialog inline displays. Keep resolution and prefixing in these shared helpers rather
  than duplicating them in apps or sites.
- Regenerate with `./x generate errors`; use `./x generate errors --check` for
  the freshness gate.
- Generated language bindings are ignored local outputs, not tracked files. Generate them
  before analysis or tests; CI package closures invoke the errors generator automatically.

## Validation

- `uv run pytest bootstrap/tests/test_error_registry.py`
- `pnpm --filter efa-error-ts check && pnpm --filter efa-error-ts test`
- `cd packages/efa_error/dart && dart analyze && flutter test`
- `cargo test -p efa-error`
