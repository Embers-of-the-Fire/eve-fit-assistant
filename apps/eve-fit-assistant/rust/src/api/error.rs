use std::fmt;

use efa_error::ErrorInfo;
use efa_error::factories;

/// Structured expected failure exposed by the FRB boundary.
///
/// Internal anyhow chains stay in Rust logs. Attributes use canonical JSON so
/// the Dart side can decode the same registry schema without string matching.
#[derive(Debug, Clone)]
pub struct NativeError {
    pub id: u32,
    pub tag: String,
    pub attributes_json: String,
}

impl NativeError {
    pub(crate) fn engine_initialization_failed(source: &str) -> Self {
        factories::native_engine_initialization_failed(source).into()
    }
}

impl From<ErrorInfo> for NativeError {
    fn from(error: ErrorInfo) -> Self {
        Self {
            id: error.id,
            tag: error.tag,
            attributes_json: serde_json::to_string(&error.attributes)
                .expect("serializing a JSON attribute map cannot fail"),
        }
    }
}

impl fmt::Display for NativeError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "native error {} ({})", self.id, self.tag)
    }
}

impl std::error::Error for NativeError {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn engine_initialization_error_preserves_registry_payload() {
        let error = NativeError::engine_initialization_failed("files");
        assert_eq!(
            error.id,
            efa_error::ErrorId::NativeEngineInitializationFailed as u32
        );
        assert_eq!(error.tag, "native.engine.initialization-failed");
        assert_eq!(
            serde_json::from_str::<serde_json::Value>(&error.attributes_json).unwrap(),
            serde_json::json!({"source": "files"})
        );
    }
}
