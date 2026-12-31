# AGENTS.md

Top-level routing and repository-wide rules for AI coding sessions. Detailed developer
documentation lives in [docs/dev/](docs/dev/README.md); read the nearest scoped `AGENTS.md`
before editing a subtree (more local instructions take precedence over this file).

## Repository-Wide Rules

- `packages/eve-fit-os/` is a Git submodule with independent history and versioning; do not
  create commits or leave unrelated parent-repository changes inside it.
- `CLAUDE.md` is a symlink to this file.
- To prevent accidental commits, agents must leave temporary files only in Git-ignored
  directories. Before finishing, remove any temporary files you created elsewhere in the repo.
- `docs/temp` is ignored by git. **DO NOT** reference files there or any other
  git-untracked location; every reference must point to a valid anchor in the git repo.
- Follow [docs/dev/engineering-conventions.md](docs/dev/engineering-conventions.md) for
  generated-code and style rules and [docs/dev/setup-and-config.md](docs/dev/setup-and-config.md)
  for environment/tooling facts (`flake.nix`, `./x --help`, and package manifests are local
  sources of truth; there is no `.cursor/rules/`, `.cursorrules`, or `opencode.json` file).
- After edits, run the relevant formatter and linter; use `./x lint` for mixed-language or
  uncertain changes.

## Security

- Do not expose secrets. To check whether a file exists, use `test -e "$file"`.
  To inspect non-secret content, a local filter may read the file but must not output,
  log, or transfer secret values. Output only known non-secret fields.
  If safe filtering cannot be guaranteed, ask for sanitized content.
- You **MUST NOT** access live environment unless explicitly required. This includes but
  is not limited to `wrangler`. Note that accessing `gh` cli is not included, which is only
  restricted by the no-write rule.
  **FOR EXPLICIT REQUIREMENT** it refers to direct speaking, like "use wrangler to locate my project".
  **IMPLICIT** usages like "update the build of worker" is not accounted - you shall never
  run commands in this context.

## UI Work

- Before changing a user-facing surface, start at
  [docs/dev/style/index.md](docs/dev/style/index.md). These are judgment rules, not hard
  constraints.
- For the multipurpose app, follow the [app guide](apps/eve-fit-assistant/AGENTS.md).
  Material 3 covers compact and desktop layouts. Keep the desktop shell visible in
  tools and keep Workspace neutral across tools.
- Reuse the nearest pattern that fits the target design. Older screens can still
  reflect an earlier design. Keep site branding and legacy app behavior scoped to
  their own surfaces.

## Error Output

- Before adding or changing user-facing errors, read
  [docs/dev/error-registry.md](docs/dev/error-registry.md) and
  [docs/dev/style/global/errors.md](docs/dev/style/global/errors.md).
- New expected user-facing failures must have a registered numeric ErrorID and use `ErrorInfo`.
  Do not introduce new raw, unregistered error messages; unrelated legacy mappings may remain
  until their incremental migration.
- Errno is `E` plus the unpadded decimal ErrorID (`E1000`, `E12002`). Use only the shared
  `formatErrno`/`format_errno` converters; never hand-format or pad errno.
- **Every non-dialog inline display of a registered error must use `formatInlineError`** and
  begin `[E<id>] `, for example `[E12002] Foo bar: baz`. Never render only `.short`, manually
  prepend an errno, or remove the prefix. This includes field errors, inline banners, and
  compact notices. Dialogs and full-page/panel states keep identity in their details instead.
- Keep numeric `id` as the sole wire and registry identity. Errno is presentation only.

## Top-Level Organization

| Area | Scoped guide |
| ---- | ------------ |
| `apps/eve-fit-assistant/` | `apps/eve-fit-assistant/AGENTS.md` |
| `packages/` | `packages/AGENTS.md` plus package-local files |
| `bootstrap/` + `x.py` | `bootstrap/AGENTS.md` |
| `data/` | `data/AGENTS.md` |
| `site/` | `site/AGENTS.md` and nested site guides |
| `worker/` | `worker/AGENTS.md` |
| `distro/` | `distro/AGENTS.md` |
| `.github/` + `ci/` | `.github/AGENTS.md`, `ci/AGENTS.md` |

## Command Routing

Use these root-level entry points first, then follow the scoped guide:

```sh
./x lint                 # all-language fix/lint/format pass
./x format               # formatting only
./x generate -f all      # all generators, then format
./x test all             # full test suite
./x build data           # selected workspace data
./x ci release verify --check-all
```

## Docs

- Documentation index and repository overview: [docs/dev/README.md](docs/dev/README.md)
- Workspace and path conventions: [docs/dev/workspace.md](docs/dev/workspace.md)
- Engineering conventions and validation: [docs/dev/engineering-conventions.md](docs/dev/engineering-conventions.md)
- Setup and environment: [docs/dev/setup-and-config.md](docs/dev/setup-and-config.md)
- Builds and tests: [docs/dev/build-and-test.md](docs/dev/build-and-test.md)
- CI and release automation: [docs/dev/ci-release.md](docs/dev/ci-release.md)
