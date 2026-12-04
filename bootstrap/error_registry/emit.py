"""Deterministic Dart, TypeScript, and Rust emitters for the error registry."""

from __future__ import annotations

import json

from typing import TYPE_CHECKING

from bootstrap.error_registry.model import RUST_KEYWORDS


if TYPE_CHECKING:
    from bootstrap.error_registry.model import ErrorAttribute
    from bootstrap.error_registry.model import ErrorDefinition
    from bootstrap.error_registry.model import ErrorRegistry


HEADER = "GENERATED CODE - DO NOT EDIT BY HAND. Regenerate with `./x generate errors`."


def emit_dart(registry: ErrorRegistry) -> str:
    chunks = [f'// {HEADER}\npart of "runtime.dart";']
    chunks.append(_dart_definitions(registry.definitions))
    chunks.append(
        """ErrorDefinition? errorDefinitionById(int id) {
  for (final definition in errorDefinitions) {
    if (definition.id == id) return definition;
  }
  return null;
}"""
    )
    constants = [
        f"  static const int {_camel(definition.slug)} = {definition.id};"
        for definition in registry.definitions
    ]
    chunks.append("abstract final class ErrorIds {\n" + "\n".join(constants) + "\n}")
    factories = [_dart_factory(definition) for definition in registry.definitions]
    chunks.append("abstract final class Errors {\n" + "\n\n".join(factories) + "\n}")
    return "\n\n".join(chunks) + "\n"


def _dart_definitions(definitions: tuple[ErrorDefinition, ...]) -> str:
    entries = []
    for definition in definitions:
        attributes = []
        for name, attribute in definition.attributes.items():
            descriptions = _dart_map(attribute.description)
            attributes.append(
                "    ErrorAttributeDefinition(\n"
                f"      name: {_dart_string(name)},\n"
                f"      type: ErrorAttributeType.{attribute.type},\n"
                f"      optional: {str(attribute.optional).lower()},\n"
                f"      description: {descriptions},\n"
                "    ),"
            )
        content = []
        for locale in ("en", "zh"):
            localized = definition.content[locale]
            content.append(
                f"      {_dart_string(locale)}: ErrorLocalizedContent(\n"
                f"        title: {_dart_string(localized.title)},\n"
                f"        short: {_dart_string(localized.short)},\n"
                "      ),"
            )
        status = (
            "" if definition.http_status is None else f"\n    httpStatus: {definition.http_status},"
        )
        entries.append(
            "  ErrorDefinition(\n"
            f"    id: {definition.id},\n"
            f"    slug: {_dart_string(definition.slug)},\n"
            f"    tag: {_dart_string(definition.tag)},\n"
            f"    severity: ErrorSeverity.{definition.severity},{status}\n"
            "    attributes: [\n" + "\n".join(attributes) + "\n    ],\n"
            "    content: {\n" + "\n".join(content) + "\n    },\n"
            "  ),"
        )
    return "const List<ErrorDefinition> errorDefinitions = [\n" + "\n".join(entries) + "\n];"


def _dart_factory(definition: ErrorDefinition) -> str:
    parameters = []
    values = []
    for name, attribute in definition.attributes.items():
        dart_type = _dart_type(attribute)
        parameter = f"{dart_type} {_camel(name)}"
        if attribute.optional:
            parameters.append(parameter)
            values.append(f"    if ({_camel(name)} != null) {_dart_string(name)}: {_camel(name)},")
        else:
            parameters.append(f"required {parameter}")
            values.append(f"    {_dart_string(name)}: {_camel(name)},")
    signature = ", ".join(parameters)
    if signature:
        signature = "{" + signature + "}"
    return (
        f"  static ErrorInfo {_camel(definition.slug)}({signature}) => ErrorInfo(\n"
        f"    id: ErrorIds.{_camel(definition.slug)},\n"
        f"    tag: {_dart_string(definition.tag)},\n"
        "    attributes: {\n" + "\n".join(values) + "\n    },\n"
        "  );"
    )


def _dart_type(attribute: ErrorAttribute) -> str:
    base = {
        "string": "String",
        "boolean": "bool",
        "int32": "int",
        "uint32": "int",
        "number": "double",
    }[attribute.type]
    return f"{base}?" if attribute.optional else base


def emit_typescript(registry: ErrorRegistry) -> str:
    chunks = [
        f"""// {HEADER}
import {{
    ErrorInfo,
    type ErrorDefinition,
}} from "./runtime";"""
    ]
    definitions = []
    for definition in registry.definitions:
        attributes = []
        for name, attribute in definition.attributes.items():
            attributes.append(
                "        {\n"
                f"            name: {_json(name)},\n"
                f"            type: {_json(attribute.type)},\n"
                f"            optional: {str(attribute.optional).lower()},\n"
                f"            description: {_json(attribute.description)},\n"
                "        },"
            )
        content = {
            locale: {
                "title": definition.content[locale].title,
                "short": definition.content[locale].short,
            }
            for locale in ("en", "zh")
        }
        status = (
            "" if definition.http_status is None else f"\n    httpStatus: {definition.http_status},"
        )
        definitions.append(
            "{\n"
            f"    id: {definition.id},\n"
            f"    slug: {_json(definition.slug)},\n"
            f"    tag: {_json(definition.tag)},\n"
            f"    severity: {_json(definition.severity)},{status}\n"
            f"    manualId: {_json(f'reference/errors/{definition.id}')},\n"
            "    attributes: [\n" + "\n".join(attributes) + "\n    ],\n"
            f"    content: {_json(content)},\n"
            "}"
        )
    chunks.append(
        "export const errorDefinitions: readonly ErrorDefinition[] = [\n"
        + ",\n".join(definitions)
        + "\n];"
    )
    chunks.append(
        """export function errorDefinitionById(id: number): ErrorDefinition | undefined {
    return errorDefinitions.find((definition) => definition.id === id);
}"""
    )
    constants = [
        f"    {_camel(definition.slug)}: {definition.id}," for definition in registry.definitions
    ]
    chunks.append("export const ErrorIds = {\n" + "\n".join(constants) + "\n} as const;")
    factories = [_typescript_factory(definition) for definition in registry.definitions]
    chunks.append("export const Errors = {\n" + "\n".join(factories) + "\n};")
    return "\n\n".join(chunks) + "\n"


def _typescript_factory(definition: ErrorDefinition) -> str:
    fields = []
    values = []
    for name, attribute in definition.attributes.items():
        optional = "?" if attribute.optional else ""
        fields.append(f"        {_camel(name)}{optional}: {_ts_type(attribute)};")
        if attribute.optional:
            values.append(
                f"            ...({_camel(name)} === undefined ? {{}} : {{ {_json(name)}: {_camel(name)} }}),"
            )
        else:
            values.append(f"            {_json(name)}: {_camel(name)},")
    if fields:
        destructured = ", ".join(_camel(name) for name in definition.attributes)
        parameters = f"{{ {destructured} }}: {{\n" + "\n".join(fields) + "\n    }"
        if all(attribute.optional for attribute in definition.attributes.values()):
            parameters += " = {}"
    else:
        parameters = ""
    return (
        f"    {_camel(definition.slug)}: ({parameters}): ErrorInfo =>\n"
        f"        new ErrorInfo(ErrorIds.{_camel(definition.slug)}, {_json(definition.tag)}, {{\n"
        + "\n".join(values)
        + "\n        }),"
    )


def _ts_type(attribute: ErrorAttribute) -> str:
    return {
        "string": "string",
        "boolean": "boolean",
        "int32": "number",
        "uint32": "number",
        "number": "number",
    }[attribute.type]


def emit_rust(registry: ErrorRegistry) -> str:
    variants = []
    constants = []
    definitions = []
    factories = []
    for definition in registry.definitions:
        variant = _pascal(definition.slug)
        variants.append(f"    {variant} = {definition.id},")
        constants.append(f"    pub const {_upper_snake(definition.slug)}: u32 = {definition.id};")
        status = "None" if definition.http_status is None else f"Some({definition.http_status})"
        definitions.append(
            "    ErrorDefinition {\n"
            f"        id: {definition.id},\n"
            f"        slug: {_rust_string(definition.slug)},\n"
            f"        tag: {_rust_string(definition.tag)},\n"
            f"        severity: ErrorSeverity::{definition.severity.capitalize()},\n"
            f"        http_status: {status},\n"
            "    },"
        )
        factories.append(_rust_factory(definition))
    try_from = "\n".join(
        f"            {definition.id} => Ok(Self::{_pascal(definition.slug)}),"
        for definition in registry.definitions
    )
    return f"""// {HEADER}

use crate::runtime::{{ErrorDefinition, ErrorSeverity}};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
#[repr(u32)]
pub enum ErrorId {{
{chr(10).join(variants)}
}}

impl ErrorId {{
{chr(10).join(constants)}
}}

impl TryFrom<u32> for ErrorId {{
    type Error = u32;

    fn try_from(value: u32) -> Result<Self, Self::Error> {{
        match value {{
{try_from}
            unknown => Err(unknown),
        }}
    }}
}}

pub const ERROR_DEFINITIONS: &[ErrorDefinition] = &[
{chr(10).join(definitions)}
];

pub fn error_definition_by_id(id: u32) -> Option<ErrorDefinition> {{
    ERROR_DEFINITIONS.iter().find(|definition| definition.id == id).copied()
}}

pub mod factories {{
    use super::ErrorId;
    use crate::runtime::ErrorInfo;
    use serde_json::Value;

{chr(10).join(factories)}
}}
"""


def _rust_factory(definition: ErrorDefinition) -> str:
    parameters = []
    statements = []
    for name, attribute in definition.attributes.items():
        rust_name = _snake(name)
        if rust_name in RUST_KEYWORDS:
            rust_name = f"r#{rust_name}"
        if attribute.type == "string":
            parameter = f"{rust_name}: impl Into<String>"
            value = f"{rust_name}.into()"
            conversion = f"Value::from({value})"
        else:
            rust_type = {"boolean": "bool", "int32": "i32", "uint32": "u32", "number": "f64"}[
                attribute.type
            ]
            parameter = f"{rust_name}: {rust_type}"
            if attribute.optional:
                parameter = f"{rust_name}: Option<{rust_type}>"
            conversion = f"Value::from({rust_name})"
        if attribute.optional and attribute.type == "string":
            parameter = f"{rust_name}: Option<impl Into<String>>"
        parameters.append(parameter)
        if attribute.optional:
            optional_value = "value.into()" if attribute.type == "string" else "value"
            statements.append(
                f"        if let Some(value) = {rust_name} {{\n"
                f"            _error_info.attributes.insert({_rust_string(name)}.to_owned(), Value::from({optional_value}));\n"
                "        }"
            )
        else:
            statements.append(
                f"        _error_info.attributes.insert({_rust_string(name)}.to_owned(), {conversion});"
            )
    return f"    pub fn {_snake(definition.slug)}({', '.join(parameters)}) -> ErrorInfo {{\n" + (
        f"        ErrorInfo::new(ErrorId::{_pascal(definition.slug)})\n    }}"
        if not statements
        else f"        let mut _error_info = ErrorInfo::new(ErrorId::{_pascal(definition.slug)});\n"
        + "\n".join(statements)
        + "\n        _error_info\n    }"
    )


def _dart_map(values: dict[str, str]) -> str:
    return (
        "{"
        + ", ".join(f"{_dart_string(key)}: {_dart_string(values[key])}" for key in ("en", "zh"))
        + "}"
    )


def _dart_string(value: str) -> str:
    return json.dumps(value, ensure_ascii=False).replace("$", r"\$")


def _rust_string(value: str) -> str:
    return json.dumps(value, ensure_ascii=False)


def _json(value: object) -> str:
    return json.dumps(value, ensure_ascii=False)


def _words(value: str) -> list[str]:
    return value.replace("_", "-").split("-")


def _camel(value: str) -> str:
    words = _words(value)
    return words[0] + "".join(word.capitalize() for word in words[1:])


def _pascal(value: str) -> str:
    return "".join(word.capitalize() for word in _words(value))


def _snake(value: str) -> str:
    return "_".join(_words(value))


def _upper_snake(value: str) -> str:
    return _snake(value).upper()
