# Error Registry

The product uses numeric ErrorIDs for expected failures that cross a component boundary or
need user-facing documentation. One source registry generates the Dart, TypeScript, and Rust
bindings, bilingual application content, and pages in the central manual registry.

## Identity Rules

- `id` is the sole identity: a non-zero `uint32`, unique across the registry, and never reused.
- `tag` is searchable diagnostic metadata only. Tags may collide and may change; consumers
  must not dispatch, localize, or link documentation by tag.
- Allocate a dedicated ID when the failure's origin or call graph is essentially different, even
  when the user-facing meaning is identical; such entries may intentionally share one tag.
- Reuse `common.unexpected` (1000) and `common.network.unavailable` (1001) across components only
  when they are the actual meaning — an otherwise unregistered unexpected failure, or an actual
  network-unavailable failure. More specific failures get their own IDs in the appropriate group.
- The source directory slug names generated symbols. It is not a runtime identity.
- Unknown IDs remain representable. Clients preserve the payload and use the registered
  `common.unexpected` content as a presentation fallback.
- Do not register every internal exception. Keep internal domain errors as needed and map
  expected failures to ErrorInfo at FRB, HTTP, storage, or UI boundaries.

## Numeric ID Groups

IDs are allocated centrally, one at a time, from the group that matches the failure's origin.
Groups help humans identify the domain and backtrace origin of an error; they are documentation
aids only and never a dispatch mechanism. Never branch on a tag or an ID range, and never treat
an unlisted ID as reserved — allocate it through the central registry before use.

| Range       | Origin group                                                                      |
| ----------- | --------------------------------------------------------------------------------- |
| 1000-1001   | Common shared meanings (`common.unexpected`, `common.network.unavailable`)        |
| 12001-12999 | Fit import, upload, and sharing app origins (server fit storage uses 32001-32099) |
| 20001-20999 | Native engine, FRB bridge, and chat                                               |
| 21001-21999 | Remote catalog, generation navigation, and provisioning                           |
| 22001-22999 | App storage, data update, checkout, channels, and repository                      |
| 23001-23999 | App self-update                                                                   |
| 24001-24999 | Character, report, and miscellaneous auxiliary app boundaries                     |
| 30001-30099 | Platform auth and account                                                         |
| 31001-31099 | Platform public posts, comments, and ships                                        |
| 32001-32099 | Rust fit storage service                                                          |
| 33001-33099 | Issue redirect and report                                                         |
| 34001-34099 | Data sync                                                                         |
| 35001-35099 | Release and download                                                              |
| 36001-36099 | Email filter                                                                      |

Live occupancy is enumerated by the definitions in `docs/errors/` and the generated bindings.

## Errno Convention

`errno` is the user-facing display form of an ErrorID: uppercase `E` followed immediately by
the **unpadded base-10 numeric ID**. For example, ID `1000` is `E1000`, ID `12002` is `E12002`,
and unknown ID `4294967295` is `E4294967295`. Brackets and the following space are added only
when building an inline message: `[E12002] The fit contains an unknown item: ...`.

- Errno is derived presentation, not a second identity. Registry lookup, manual URLs, and wire
  envelopes continue to use the numeric `id`; do not add an errno string to the payload.
- Use `formatErrno` in Dart and TypeScript or `format_errno` in Rust. Never pad IDs, parse errno
  back into an identity, or hand-assemble errno strings at feature call sites.
- Unknown IDs keep their original errno even though their text comes from the generic fallback.

## Source Layout

```text
docs/errors/<source-slug>/
  spec.yaml
  content.en.md
  content.zh.md
```

Example:

```yaml
id: 12002
tag: fit.import.unknown-type
severity: error
http_status: 422 # optional, for HTTP-producing boundaries
attributes:
  type_name:
    type: string
    description:
      en: The unresolved type name from the imported fit.
      zh: 导入配置中无法解析的物品名称。
content:
  en:
    title: Unknown item type
    short: "The fit contains an unknown item: {type_name}. Update the game data and try again."
  zh:
    title: 未知物品类型
    short: "配置包含未知物品：{type_name}。请更新游戏数据后重试。"
```

`title` and `short` are plain, single-paragraph text. Short content may use `{attribute_name}`
placeholders; both locales must declare the same placeholders and every placeholder must have
an attribute schema. The two Markdown files contain the full manual explanation and recovery
guidance. Attribute types currently supported by every emitter are `string`, `boolean`,
`int32`, `uint32`, and `number`; optional attributes use `optional: true`.

Changing copy or optional documentation does not require a new ID. Changing an error's meaning,
changing an attribute type, or adding a required attribute does. Optional additions are
wire-compatible.

## Generation

```sh
./x generate errors          # validate and emit Dart + TypeScript + Rust
./x generate errors --check  # read-only, formatter-aware freshness check
```

The Dart, TypeScript, and Rust bindings are generated local outputs and are ignored by Git, not
tracked. Run `./x generate errors` before analyzing or testing a consumer package; the package
codegen graph runs the `errors` step for those checks. The `--check` freshness check expects the
local generated outputs to already exist.

Do not edit them manually or commit them. `./x generate errors --check` validates source and
checks generated output freshness without writing files. The tracked
`bootstrap/error_registry/` implementation owns strict source validation, normalization,
deterministic emitters, and formatter-aware checking. The compiler rejects
unknown keys, duplicate IDs, malformed slugs/tags/attributes, missing locales, Markdown in
short content, and invalid or mismatched placeholders. Duplicate tags are deliberately valid
and have regression tests.

The `errors` step is part of `./x generate all`. FRB depends on it, and app manual assets depend
on both it and protobuf generation. Dart, TypeScript, and Rust error package checks include it
through the package codegen closure.

## Runtime And Wire Contract

The canonical JSON envelope is:

```json
{
  "error": {
    "id": 12002,
    "tag": "fit.import.unknown-type",
    "attributes": { "type_name": "Example" }
  }
}
```

Services migrating from the legacy `{error: string, message}` response may add `error_id`,
`tag`, and `attributes` at the top level. Both Dart and TypeScript decoders accept canonical
and additive envelopes. The numeric ID wins if a tag differs. Raw server messages remain
legacy diagnostics and are not the authoritative localized UI copy.

During the additive migration, producers keep the legacy fields and response metadata their
consumers already use: `error` string codes, `message`, HTTP statuses, retry/cache/CORS headers,
and successful response shapes stay unchanged. Legacy `details`, fit-validation `issues`,
`latest_snapshot_hash`, and similar arrays remain as sibling fields; registry attributes stay
safe declared scalars, so never JSON-encode an array into a string attribute. Validation arrays
either stay legacy fields or have individual entries additively enriched with numeric error
payloads. WebSocket failure frames carry the same additive numeric payload as HTTP errors.
Release/download partial per-channel artifact failures keep the legacy string map and add a
parallel structured map, and plain-text API failure bodies become additive JSON while successful
file downloads and redirects stay unchanged.

Unexpected 500 and upstream faults emit `ErrorInfo` for `common.unexpected` (1000): log the real
exception chain and scrub unsafe internal text from the response. Terminal non-HTTP boundaries
that can only present text — the email filter's SMTP rejection — use the shared TypeScript
`formatInlineError` with English content instead of hand-building an errno prefix, and no errno
wire field is added.

FRB expected errors use `Result<T, NativeError>`. The bridge logs its internal `anyhow` chain,
then exposes `id`, `tag`, and canonical `attributes_json`; Dart reconstructs `ErrorInfo` without
message matching.

## Central Manual Registry

`bootstrap/error_registry/manual.py` converts definitions into normal `ManualDocNode` values
under `reference/errors/<id>`. `load_manual_tree()` adds that folder to the existing `reference`
section. Consequently the existing manual builders include error pages in:

- app-bundled manual content and navigation;
- app manual search;
- `site/manual` pages and sidebar;
- `efa://manual/reference/errors/<id>` links.

There is no separate error-documentation registry or hosted service. Duplicate tags still
produce separate documents because document identity is the numeric ID.

## Presentation

Use `resolveErrorContent` in framework-independent code. Full app/panel errors use
`AppErrorView`; the platform web UI uses `ErrorNotice`.

**Every non-dialog inline display of a registered error must contain errno.** Use
`formatInlineError(error, locale: locale)` in Dart or `formatInlineError(error, locale)` in
TypeScript instead of resolving `.short` at the call site. The helper produces:

```text
[E12002] The fit contains an unknown item: Example. Update the game data and try again.
```

This rule covers field errors, inline banners, and compact inline notices. Do not manually
prepend `[E...]`, omit it, or construct a localized inline message through another path. Unknown
IDs use the same shape with their original ID and generic fallback text. Dialogs and
full-page/panel states keep the ErrorID in technical details and do not need an inline prefix.

Feature code chooses placement and recovery actions; registry content stays identical across
those surfaces. Existing unregistered legacy errors may retain their behavior until migrated,
but new expected user-facing failures must be registered rather than introducing new non-errno
output.
