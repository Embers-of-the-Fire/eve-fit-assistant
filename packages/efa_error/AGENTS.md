# EFA Error Registry

Scope: `packages/efa_error/` and the source registry in `docs/errors/`.

- `docs/errors/<slug>/spec.yaml` plus `content.en.md` and `content.zh.md` are the
  source of truth. Never edit `*.generated.*` outputs by hand.
- Numeric IDs are the sole identity and must be unique. Tags are metadata only;
  duplicate tags are valid and must never cause deduplication.
- Keep the Dart and TypeScript runtimes framework-independent.
- Regenerate with `./x generate errors`; use `./x generate errors --check` for
  the freshness gate.

## Validation

- `uv run pytest bootstrap/tests/test_error_registry.py`
- `pnpm --filter efa-error-ts check && pnpm --filter efa-error-ts test`
- `cd packages/efa_error/dart && dart analyze && flutter test`
- `cargo test -p efa-error`
