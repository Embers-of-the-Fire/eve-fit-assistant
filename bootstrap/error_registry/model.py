"""Validated source model for the cross-runtime error registry."""

from __future__ import annotations

import re

from pathlib import Path
from typing import Literal

import yaml

from pydantic import BaseModel
from pydantic import ConfigDict
from pydantic import Field
from pydantic import field_validator
from pydantic import model_validator


ERROR_SOURCE_ROOT = Path(__file__).resolve().parents[2] / "docs" / "errors"
REQUIRED_LOCALES = ("zh", "en")
SLUG_PATTERN = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
TAG_PATTERN = re.compile(r"^[a-z0-9][a-z0-9-]*(?:\.[a-z0-9][a-z0-9-]*)+$")
ATTRIBUTE_PATTERN = re.compile(r"^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$")
PLACEHOLDER_PATTERN = re.compile(r"\{([a-z][a-z0-9]*(?:_[a-z0-9]+)*)\}")
MARKDOWN_PATTERN = re.compile(
    r"(?:^|\n)\s{0,3}#{1,6}\s|[`\[\]<>]|\*\*|__|https?://"
    r"|(?<!\w)\*(?=\S)[^*\n]*?(?<=\S)\*(?!\w)"
    r"|(?<!\w)_(?=\S)[^_\n]*?(?<=\S)_(?!\w)"
)
RUST_KEYWORDS = frozenset(
    {
        "abstract",
        "as",
        "async",
        "await",
        "become",
        "box",
        "break",
        "const",
        "continue",
        "crate",
        "do",
        "dyn",
        "else",
        "enum",
        "extern",
        "false",
        "final",
        "fn",
        "for",
        "gen",
        "if",
        "impl",
        "in",
        "let",
        "loop",
        "macro",
        "match",
        "mod",
        "move",
        "mut",
        "override",
        "priv",
        "pub",
        "ref",
        "return",
        "self",
        "Self",
        "static",
        "struct",
        "super",
        "trait",
        "true",
        "try",
        "type",
        "typeof",
        "unsafe",
        "unsized",
        "use",
        "virtual",
        "where",
        "while",
        "yield",
    }
)
RUST_NON_RAW_IDENTIFIERS = frozenset({"crate", "self", "super", "Self"})


class StrictModel(BaseModel):
    model_config = ConfigDict(extra="forbid")


class ErrorAttribute(StrictModel):
    """A JSON-safe attribute supported by every generated runtime."""

    type: Literal["string", "boolean", "int32", "uint32", "number"]
    optional: bool = False
    description: dict[str, str]

    @field_validator("description")
    @classmethod
    def validate_description(cls, value: dict[str, str]) -> dict[str, str]:
        return _validate_localized_text(value, "attribute description")


class ErrorContent(StrictModel):
    title: str
    short: str

    @field_validator("title", "short")
    @classmethod
    def validate_plain_text(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("content must not be empty")
        if "\n" in value or "\r" in value:
            raise ValueError("title and short content must be a single paragraph")
        if MARKDOWN_PATTERN.search(value):
            raise ValueError("title and short content must be plain text without Markdown/HTML")
        return value


class ErrorDefinition(StrictModel):
    """One registry entry; ``slug`` comes from its source directory."""

    id: int = Field(gt=0, le=0xFFFFFFFF)
    tag: str
    severity: Literal["info", "warning", "error"] = "error"
    http_status: int | None = Field(default=None, ge=400, le=599)
    attributes: dict[str, ErrorAttribute] = Field(default_factory=dict)
    content: dict[str, ErrorContent]
    slug: str = ""
    documentation: dict[str, str] = Field(default_factory=dict)

    @field_validator("tag")
    @classmethod
    def validate_tag(cls, value: str) -> str:
        if not TAG_PATTERN.fullmatch(value):
            raise ValueError(f"tag must match {TAG_PATTERN.pattern}")
        return value

    @field_validator("attributes")
    @classmethod
    def validate_attributes(cls, value: dict[str, ErrorAttribute]) -> dict[str, ErrorAttribute]:
        for name in value:
            if not ATTRIBUTE_PATTERN.fullmatch(name):
                raise ValueError(f"invalid attribute name {name!r}")
            if name in RUST_NON_RAW_IDENTIFIERS:
                raise ValueError(f"attribute name {name!r} cannot be a Rust raw identifier")
        return value

    @field_validator("content")
    @classmethod
    def validate_content(cls, value: dict[str, ErrorContent]) -> dict[str, ErrorContent]:
        if set(value) != set(REQUIRED_LOCALES):
            raise ValueError(f"content must contain exactly {', '.join(REQUIRED_LOCALES)}")
        return value

    @property
    def manual_id(self) -> str:
        return f"reference/errors/{self.id}"

    @model_validator(mode="after")
    def validate_placeholders(self) -> ErrorDefinition:
        placeholders: dict[str, set[str]] = {}
        for locale, content in self.content.items():
            placeholders[locale] = set(PLACEHOLDER_PATTERN.findall(content.short))
            unknown = placeholders[locale] - self.attributes.keys()
            if unknown:
                raise ValueError(
                    f"{locale} short content references undeclared attributes: "
                    f"{', '.join(sorted(unknown))}"
                )
        if placeholders["en"] != placeholders["zh"]:
            raise ValueError("zh and en short content must use the same placeholders")
        return self


class ErrorRegistry:
    """Immutable-by-convention normalized registry sorted by numeric ID."""

    def __init__(self, definitions: list[ErrorDefinition]) -> None:
        by_id: dict[int, ErrorDefinition] = {}
        by_slug: dict[str, ErrorDefinition] = {}
        for definition in definitions:
            previous_id = by_id.get(definition.id)
            if previous_id is not None:
                raise ValueError(
                    f"Duplicate ErrorID {definition.id}: "
                    f"{previous_id.slug!r} and {definition.slug!r}"
                )
            previous_slug = by_slug.get(definition.slug)
            if previous_slug is not None:
                raise ValueError(f"Duplicate error source slug: {definition.slug!r}")
            by_id[definition.id] = definition
            by_slug[definition.slug] = definition
        self.definitions = tuple(by_id[key] for key in sorted(by_id))
        self.by_id = by_id
        self.by_slug = by_slug

    def require(self, error_id: int) -> ErrorDefinition:
        return self.by_id[error_id]


def _validate_localized_text(value: dict[str, str], label: str) -> dict[str, str]:
    if set(value) != set(REQUIRED_LOCALES):
        raise ValueError(f"{label} must contain exactly {', '.join(REQUIRED_LOCALES)}")
    for locale, text in value.items():
        if not text.strip() or "\n" in text or "\r" in text:
            raise ValueError(f"{label}.{locale} must be non-empty single-line text")
    return value


def load_registry(root: Path = ERROR_SOURCE_ROOT) -> ErrorRegistry:
    """Load and validate every error source directory under ``root``."""

    definitions: list[ErrorDefinition] = []
    if not root.exists():
        raise FileNotFoundError(f"Error registry source directory not found: {root}")
    for directory in sorted(path for path in root.iterdir() if path.is_dir()):
        slug = directory.name
        if not SLUG_PATTERN.fullmatch(slug):
            raise ValueError(f"Invalid error source slug {slug!r}: {directory}")
        spec_path = directory / "spec.yaml"
        try:
            raw = spec_path.read_text(encoding="utf-8")
        except FileNotFoundError as exception:
            raise ValueError(f"Missing error specification: {spec_path}") from exception
        try:
            parsed = yaml.safe_load(raw)
        except yaml.YAMLError as exception:
            raise ValueError(
                f"Invalid YAML in error specification {spec_path}: {exception}"
            ) from exception
        if not isinstance(parsed, dict):
            raise TypeError(f"Error specification must contain a YAML mapping: {spec_path}")
        parsed["slug"] = slug
        documentation: dict[str, str] = {}
        for locale in REQUIRED_LOCALES:
            path = directory / f"content.{locale}.md"
            try:
                documentation[locale] = path.read_text(encoding="utf-8").strip()
            except FileNotFoundError as exception:
                raise ValueError(f"Missing localized error documentation: {path}") from exception
            if not documentation[locale]:
                raise ValueError(f"Error documentation must not be empty: {path}")
        parsed["documentation"] = documentation
        try:
            definitions.append(ErrorDefinition.model_validate(parsed))
        except ValueError as exception:
            raise ValueError(f"Invalid error specification {spec_path}: {exception}") from exception
    if not definitions:
        raise ValueError(f"Error registry must declare at least one error: {root}")
    return ErrorRegistry(definitions)
