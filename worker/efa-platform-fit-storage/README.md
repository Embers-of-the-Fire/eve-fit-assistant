# efa-platform-fit-storage

Pure, content-addressed fit store: a Cloudflare Worker (worker-rs) that accepts
a fit-state upload, computes the fit's statistics with the `eve-fit-os`
fitting engine, stores the result as a self-contained `FitSnapshot`, and
serves snapshots by fit hash. It knows nothing about posts, threads, or
listing.

This worker has **no public route**; it is reachable only through the
`FIT_STORAGE` service binding of `efa-platform-api`. Authentication lives in
`efa-platform-api`; this worker performs no credential checks.

## API

Protobuf-only (`application/x-protobuf`); error responses keep the JSON
envelope.

| Endpoint                                      | Request                          | Response                                                       |
| --------------------------------------------- | -------------------------------- | -------------------------------------------------------------- |
| `POST /platform/storage/fit/submit`           | `FitUploadRequest` protobuf body | `FitStoreResponse` protobuf                                    |
| `GET /platform/storage/fit/by-hash/:fit_hash` | —                                | `FitSnapshot` protobuf bytes; 404 if unknown                   |
| `GET /platform/storage/fit/health`            | —                                | 200 JSON `{ "ok": true }` after a `SELECT 1` on both databases |

The wire messages live in `data/schema/fit_request.proto` (package `fit`).
The fit hash is `lowercase_hex(sha256(canonical FitState bytes))`; the
canonical form sorts every repeated collection (see `src/hash.rs`).

Oversized free-text fields are rejected with 400 `bad_request` before
canonicalization (limits in Unicode code points): `fit_name` ≤ 100,
`description` ≤ 4000.

When the requested `(server_id, snapshot_hash)` has no completed registry row,
the submit either fails or — with explicit uploader consent
(`FitUploadRequest.allow_latest_snapshot_fallback`) — reproduces the fit with
the server's latest completed snapshot for the same `server_id`. The error
envelope then carries `latest_snapshot_hash` so clients can ask for that
consent; `FitStoreResponse.snapshot_hash` / `snapshot_fallback` report which
snapshot actually computed the result. Fits are stored per
`(fit_hash, snapshot_hash)` variant (`requested_snapshot_hash` records the
fallback provenance), so a re-upload under the originally requested snapshot —
once ingested — recomputes into its own variant instead of short-circuiting on
the fallback entry; reads addressed by bare fit hash serve the newest variant.

Error responses are JSON with the legacy envelope plus the additive error-registry
identity: `{ "error": <code>, "message": <string>, "error_id": <uint32>, "tag":
<string>, "attributes": <object> }` (+ an `issues` array for `validation_failed`,
+ `latest_snapshot_hash` for `snapshot_incomplete` when a fallback candidate
exists). `error`/`message` are the legacy compatibility fields; `error_id`/`tag`/
`attributes` are the shared registry identity (sources in `docs/errors/`, IDs
32001-32099 for this service) that clients resolve for localized content — the
numeric ID wins over the legacy code, and the tag is diagnostic metadata only.
`attributes` carries declared safe scalars only; the `issues` array and
`latest_snapshot_hash` stay legacy sibling fields and are never JSON-encoded into
attributes. 5xx responses scrub `message` to `internal server error`, log the raw
cause server-side, and use the shared `common.unexpected` identity (1000).

| Status | Code                  | ErrorID | Condition                                                                                                                                                  |
| ------ | --------------------- | ------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 400    | `bad_request`         | 32001   | Unreadable body or malformed `FitUploadRequest` protobuf                                                                                                   |
| 400    | `bad_request`         | 32002   | Structural validation failure (slot bounds, item references, value ranges)                                                                                 |
| 400    | `bad_request`         | 32003   | `snapshot_hash` is not a 64-character ASCII hexadecimal string                                                                                             |
| 404    | `not_found`           | 32007   | Unknown fit hash                                                                                                                                           |
| 404    | `not_found`           | 32008   | Unknown route                                                                                                                                              |
| 409    | `snapshot_incomplete` | 32004   | `(server_id, snapshot_hash)` has no completed row in the `snapshots` registry; carries `latest_snapshot_hash` when a same-server fallback candidate exists |
| 422    | `unknown_type`        | 32005   | A referenced type ID has no row in the snapshot                                                                                                            |
| 422    | `validation_failed`   | 32006   | Engine `validate_fit` returned Error-level issues                                                                                                          |
| 500    | `internal`            | 1000    | Unexpected failure (D1, response construction, binding configuration)                                                                                      |

## How it works

- Engine data comes from the `efa-snapshot-registry` D1 database
  (populated by `worker/efa-platform-data-sync`), addressed by the
  client-supplied `(server_id, snapshot_hash)`. The selector is resolved to
  the registry's `snapshot_id` (requiring `completed_at IS NOT NULL`, cached
  per isolate). Each family is stored as folded ≤512 KiB segments
  (`folded_blobs` ⋈ `snapshot_family_segments`): subset reads route entry ids
  through the segment catalog's `[first_entry_id, last_entry_id]` ranges and
  binary-search the segment index; whole families fetch all segments. Raw
  segments (content-addressed, shared across snapshots) and per-family
  catalogs are cached in the isolate. A 3-round
  transitive-closure prefetch (`src/prefetch.rs`) loads exactly the
  reachable rows; a `thread_local!` isolate cache makes warm requests
  zero-query.
- `eve-fit-os` is used with `default-features = false`; the worker decodes
  `efos.*` rows itself and implements `InfoProvider` (`src/provider.rs`).
  Getter misses degrade to zero-value placeholders and are counted/logged,
  never a wasm trap.
- Fits that pass `calculate` + `validate_fit` are stored in the `efa-platform`
  D1 database (`migrations/0001_init.sql`, `0002_snapshot_variants.sql`): one
  `fits` row per `(canonical hash, computation snapshot)` variant (idempotent
  re-submits of the same variant skip computation). The `posts` table in the
  same database is owned by `efa-platform-api`.
- At submit time only, each used type's icon is resolved through the EFA
  storage catalog chain (`src/icons.rs`:
  `channels/heads/channels.json` → head `metadata.json` → generation
  `resources.pb2` → the server's `ResourceIndex`) and baked into the snapshot
  as `SnapshotType.icon_url` — an absolute, immutable, content-addressed blob
  URL under `STORAGE_ORIGIN` (`efa/v2/assets/blobs/...`, `identHash =
  SHA-256(resource_id)`; graphic IDs preferred over icon IDs, matching the
  app). Resolution is best-effort and cached (Cloudflare Cache API plus
  in-isolate memoization of the immutable, content-addressed bodies): any
  failure — including a missing `STORAGE_ORIGIN` var — leaves `icon_url`
  unset and consumers fall back to the public EVE image server keyed by
  `type_id`. There is no rebake-on-read; pre-existing fits rely on the
  fallback until re-submitted.
- Statistics are a field-for-field port of the app's
  `lib/features/fit_io/snapshot_export.dart::_statistics` (`src/statistics.rs`).

## Local development

```sh
cargo build -p efa-platform-fit-storage   # host build
cargo test -p efa-platform-fit-storage    # host unit tests
worker-build --release                    # wasm build (output: build/)
wrangler dev                              # local smoke (miniflare D1)
```

The engine's `build.rs` requires `packages/eve-fit-os/.env` even with
default-features off. On developer machines `./x dev env write-backend` has
already written a real one and nothing else is needed. Otherwise
`gen_engine_json.py` (stdlib + PyYAML) regenerates the negative-only patch
JSONs from the submodule's tracked `data/patches/*.yaml` into the gitignored
`engine-json/` directory, and `install-build.sh` writes a minimal `.env`
pointing at it (never overwriting an existing one).

## Preview environment

`wrangler deploy --env preview` targets the `[env.preview]` preview chain:
`FIT_DB` points at the disposable
`efa-platform-test` database; `PLATFORM_DB` stays on `efa-snapshot-registry`
(engine data is read-only and shared).

## Deployment (one-time setup)

1. `wrangler d1 create efa-platform` / `efa-platform-test` → paste the real
   `database_id`s into `wrangler.toml`.
2. `wrangler d1 migrations apply efa-platform --remote` (and `--env preview`
   for the test database). Migration filenames must never collide with those
   of `efa-platform-api` — wrangler records applied filenames per database.
3. Cloudflare Git integration: build command runs `./install-build.sh` then
   `wrangler deploy` (same pattern as `worker/release`; no GitHub Actions
   changes). The `FIT_STORAGE_TOKEN` secret lives on `efa-platform-api`, not
   here.
