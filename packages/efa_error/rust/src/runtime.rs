use std::collections::BTreeMap;
use std::fmt;

use serde::Serialize;
use serde_json::Value;

use crate::ErrorId;
use crate::error_definition_by_id;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum ErrorSeverity {
    Info,
    Warning,
    Error,
}

/// Formats an ErrorID as its display errno: `E` plus the unpadded decimal ID.
pub fn format_errno(id: u32) -> String {
    format!("E{id}")
}

#[derive(Debug, Clone, Copy)]
pub struct ErrorDefinition {
    pub id: u32,
    pub slug: &'static str,
    pub tag: &'static str,
    pub severity: ErrorSeverity,
    pub http_status: Option<u16>,
}

/// A concrete error instance. Unknown numeric IDs remain representable.
#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct ErrorInfo {
    pub id: u32,
    pub tag: String,
    pub attributes: BTreeMap<String, Value>,
}

impl ErrorInfo {
    pub fn new(id: ErrorId) -> Self {
        let definition = error_definition_by_id(id as u32).expect("generated ErrorId must resolve");
        Self {
            id: id as u32,
            tag: definition.tag.to_owned(),
            attributes: BTreeMap::new(),
        }
    }

    pub fn unknown(id: u32, tag: impl Into<String>) -> Self {
        Self {
            id,
            tag: tag.into(),
            attributes: BTreeMap::new(),
        }
    }

    pub fn with_attribute(mut self, name: impl Into<String>, value: impl Into<Value>) -> Self {
        self.attributes.insert(name.into(), value.into());
        self
    }

    pub fn definition(&self) -> Option<ErrorDefinition> {
        error_definition_by_id(self.id)
    }

    pub fn envelope(&self) -> Value {
        serde_json::json!({ "error": self })
    }
}

impl fmt::Display for ErrorInfo {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "EFA error {} ({})", self.id, self.tag)
    }
}

impl std::error::Error for ErrorInfo {}
