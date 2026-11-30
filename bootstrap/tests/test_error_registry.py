from __future__ import annotations

from typing import TYPE_CHECKING
from unittest.mock import patch

import pytest

from bootstrap.docs import manual as manual_builder
from bootstrap.error_registry.emit import emit_dart
from bootstrap.error_registry.emit import emit_rust
from bootstrap.error_registry.emit import emit_typescript
from bootstrap.error_registry.model import load_registry


if TYPE_CHECKING:
    from pathlib import Path


def _write_error(
    root: Path,
    slug: str,
    error_id: int,
    *,
    tag: str = "fit.import.format-error",
    short_en: str = "Plain text description.",
    short_zh: str = "纯文本说明。",
) -> None:
    directory = root / slug
    directory.mkdir(parents=True)
    (directory / "spec.yaml").write_text(
        f"id: {error_id}\n"
        f"tag: {tag}\n"
        "content:\n"
        "  en:\n"
        "    title: Error title\n"
        f"    short: {short_en}\n"
        "  zh:\n"
        "    title: 错误标题\n"
        f"    short: {short_zh}\n",
        encoding="utf-8",
    )
    for locale in ("en", "zh"):
        (directory / f"content.{locale}.md").write_text(
            "## Details\n\nRecovery guidance.\n", encoding="utf-8"
        )


def test_real_registry_has_unique_sorted_ids() -> None:
    registry = load_registry()
    ids = [definition.id for definition in registry.definitions]
    assert ids == sorted(ids)
    assert len(ids) == len(set(ids))


def test_duplicate_tags_are_preserved_without_deduplication(tmp_path: Path) -> None:
    _write_error(tmp_path, "first-error", 100)
    _write_error(tmp_path, "second-error", 101)

    registry = load_registry(tmp_path)

    assert [definition.id for definition in registry.definitions] == [100, 101]
    assert registry.definitions[0].tag == registry.definitions[1].tag


def test_duplicate_numeric_id_is_rejected(tmp_path: Path) -> None:
    _write_error(tmp_path, "first-error", 100)
    _write_error(tmp_path, "second-error", 100, tag="other.error")

    with pytest.raises(ValueError, match="Duplicate ErrorID 100"):
        load_registry(tmp_path)


def test_short_content_rejects_markup(tmp_path: Path) -> None:
    _write_error(tmp_path, "bad-content", 100, short_en="'**Formatted** text'")

    with pytest.raises(ValueError, match="plain text"):
        load_registry(tmp_path)


def test_locale_placeholders_must_match(tmp_path: Path) -> None:
    directory = tmp_path / "bad-placeholders"
    _write_error(tmp_path, directory.name, 100)
    spec = directory / "spec.yaml"
    spec.write_text(
        spec.read_text(encoding="utf-8")
        .replace("short: Plain text description.", "short: 'Value {value_en}'")
        .replace("short: 纯文本说明。", "short: '值 {value_zh}'"),
        encoding="utf-8",
    )

    with pytest.raises(ValueError, match="undeclared attributes"):
        load_registry(tmp_path)


def test_emitters_generate_id_lookup_and_typed_factories() -> None:
    registry = load_registry()

    dart = emit_dart(registry)
    typescript = emit_typescript(registry)
    rust = emit_rust(registry)

    assert "fitImportUnknownType({required String typeName})" in dart
    assert "errorDefinitionById(int id)" in dart
    assert "errorDefinitionById(id: number)" in typescript
    assert "retryAfterSeconds: number;" in typescript
    assert "pub fn native_engine_initialization_failed(source: impl Into<String>)" in rust
    assert "error_definition_by_id" in rust
    assert "definitionByTag" not in dart + typescript + rust


def test_error_documents_join_central_manual_registry(tmp_path: Path) -> None:
    error_root = tmp_path / "errors"
    _write_error(error_root, "first-error", 1000)
    _write_error(error_root, "second-error", 999)
    manual_root = tmp_path / "manual"
    reference = manual_root / "reference"
    reference.mkdir(parents=True)
    (manual_root / "folder.yaml").write_text("children:\n  - reference\n", encoding="utf-8")
    (reference / "folder.yaml").write_text(
        "id: reference\nname:\n  en: Reference\n  zh: 参考\n", encoding="utf-8"
    )

    with (
        patch.object(manual_builder, "MANUAL_SOURCE_ROOT", manual_root),
        patch("bootstrap.error_registry.model.ERROR_SOURCE_ROOT", error_root),
    ):
        root = manual_builder.load_manual_tree()

    errors = root.folders[0].folders[0]
    assert errors.id == "reference/errors"
    assert [doc.id for doc in errors.docs] == ["reference/errors/999", "reference/errors/1000"]
    assert [doc.order for doc in errors.docs] == [0, 1]
    assert [doc.localizations["en"].title for doc in errors.docs] == [
        "[E999] Error title",
        "[E1000] Error title",
    ]
    assert [doc.localizations["zh"].title for doc in errors.docs] == [
        "[E999] 错误标题",
        "[E1000] 错误标题",
    ]
    assert len(errors.docs) == 2
    assert "**ErrorID:** `999`" in errors.docs[0].localizations["en"].body_markdown
