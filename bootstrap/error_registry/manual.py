"""Expose error definitions as nodes in the central manual registry."""

from __future__ import annotations

import re

from typing import TYPE_CHECKING

from bootstrap.error_registry.model import ErrorDefinition
from bootstrap.error_registry.model import load_registry


if TYPE_CHECKING:
    from bootstrap.docs.manual import ManualFolderNode


FOLDER_NAME = {"en": "Error Reference", "zh": "错误参考"}
FOLDER_DESCRIPTION = {
    "en": "Stable ErrorIDs, attributes, and recovery guidance.",
    "zh": "稳定的 ErrorID、属性与恢复指南。",
}
LABELS = {
    "en": {
        "tag": "Tag",
        "severity": "Severity",
        "http": "HTTP status",
        "attributes": "Attributes",
        "name": "Name",
        "type": "Type",
        "required": "Required",
        "description": "Description",
        "yes": "Yes",
        "no": "No",
    },
    "zh": {
        "tag": "标签",
        "severity": "级别",
        "http": "HTTP 状态",
        "attributes": "属性",
        "name": "名称",
        "type": "类型",
        "required": "必需",
        "description": "说明",
        "yes": "是",
        "no": "否",
    },
}


def load_error_folder() -> ManualFolderNode | None:
    """Load generated-reference nodes, or return None when no sources exist."""

    from bootstrap.error_registry.model import ERROR_SOURCE_ROOT

    if not ERROR_SOURCE_ROOT.exists():
        return None

    from bootstrap.docs.manual import ManualDocLocalization
    from bootstrap.docs.manual import ManualDocNode
    from bootstrap.docs.manual import ManualFolderNode
    from bootstrap.docs.manual import content_file_hash

    folder = ManualFolderNode(
        id="reference/errors",
        order=0,
        name=dict(FOLDER_NAME),
        description=dict(FOLDER_DESCRIPTION),
    )
    definitions = sorted(
        load_registry(ERROR_SOURCE_ROOT).definitions, key=lambda definition: definition.id
    )
    for order, definition in enumerate(definitions):
        localizations = {}
        for locale in ("en", "zh"):
            localizations[locale] = ManualDocLocalization(
                locale=locale,
                title=f"[E{definition.id}] {definition.content[locale].title}",
                summary=_documentation_summary(definition.documentation[locale]),
                body_markdown=render_documentation(definition, locale),
                content_hash=content_file_hash(definition.manual_id, locale),
            )
        folder.docs.append(
            ManualDocNode(id=definition.manual_id, order=order, localizations=localizations)
        )
    return folder


def _documentation_summary(markdown: str) -> str:
    for block in markdown.split("\n\n"):
        text = " ".join(line.strip() for line in block.splitlines()).strip()
        if text and not text.startswith("#"):
            return text
    raise ValueError("Error documentation must contain a non-heading summary paragraph")


def render_documentation(definition: ErrorDefinition, locale: str) -> str:
    """Render generated metadata followed by the authored localized body."""

    labels = LABELS[locale]
    lines = [
        f"**ErrorID:** `{definition.id}`  ",
        f"**{labels['tag']}:** `{definition.tag}`  ",
        f"**{labels['severity']}:** `{definition.severity}`",
    ]
    if definition.http_status is not None:
        lines.append(f"  \n**{labels['http']}:** `{definition.http_status}`")
    if definition.attributes:
        lines.extend(
            [
                "",
                f"## {labels['attributes']}",
                "",
                f"| {labels['name']} | {labels['type']} | {labels['required']} | {labels['description']} |",
                "| --- | --- | --- | --- |",
            ]
        )
        for name, attribute in definition.attributes.items():
            required = labels["no"] if attribute.optional else labels["yes"]
            description = re.sub(r"(?<!\\)\|", r"\\|", attribute.description[locale])
            lines.append(f"| `{name}` | `{attribute.type}` | {required} | {description} |")
    lines.extend(["", definition.documentation[locale]])
    return "\n".join(lines).strip() + "\n"
