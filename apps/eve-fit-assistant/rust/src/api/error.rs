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

    /// `chat.model-listing.failed` (20002): the provider's model list
    /// endpoint request failed.
    pub(crate) fn chat_model_listing_failed(provider: &str) -> Self {
        factories::chat_model_listing_failed(provider).into()
    }

    /// `chat.config.invalid` (20003): the model-listing path rejected the
    /// configuration (or could not build a client from it).
    pub(crate) fn chat_model_listing_config_invalid(provider: &str, field: Option<&str>) -> Self {
        factories::chat_model_listing_config_invalid(provider, field).into()
    }

    /// `chat.config.invalid` (20004): session creation or turn preparation
    /// rejected the configuration (or could not build a client from it).
    pub(crate) fn chat_session_config_invalid(provider: &str, field: Option<&str>) -> Self {
        factories::chat_session_config_invalid(provider, field).into()
    }

    /// `chat.completion.failed` (20005): a one-shot turn (connection test)
    /// failed.
    pub(crate) fn chat_completion_failed(provider: &str) -> Self {
        factories::chat_completion_failed(provider).into()
    }

    /// `chat.stream.failed` (20006): a streaming turn failed.
    pub(crate) fn chat_stream_failed(provider: &str) -> Self {
        factories::chat_stream_failed(provider).into()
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

    /// The chat constructors must stay in lockstep with the generated
    /// registry factories.
    #[test]
    fn chat_errors_carry_registry_identity_and_safe_attributes() {
        let cases = [
            (
                NativeError::chat_model_listing_failed("deepseek"),
                20002,
                "chat.model-listing.failed",
                serde_json::json!({"provider": "deepseek"}),
            ),
            (
                NativeError::chat_model_listing_config_invalid("openai", Some("api_key")),
                20003,
                "chat.config.invalid",
                serde_json::json!({"provider": "openai", "field": "api_key"}),
            ),
            (
                NativeError::chat_session_config_invalid("anthropic", Some("proxy_url")),
                20004,
                "chat.config.invalid",
                serde_json::json!({"provider": "anthropic", "field": "proxy_url"}),
            ),
            (
                NativeError::chat_completion_failed("openai"),
                20005,
                "chat.completion.failed",
                serde_json::json!({"provider": "openai"}),
            ),
            (
                NativeError::chat_stream_failed("anthropic"),
                20006,
                "chat.stream.failed",
                serde_json::json!({"provider": "anthropic"}),
            ),
        ];
        for (error, id, tag, attributes) in cases {
            assert_eq!(error.id, id);
            assert_eq!(error.tag, tag);
            assert_eq!(
                serde_json::from_str::<serde_json::Value>(&error.attributes_json).unwrap(),
                attributes
            );
        }
    }

    #[test]
    fn chat_config_invalid_omits_unknown_field() {
        let error = NativeError::chat_session_config_invalid("openai", None);
        assert_eq!(
            serde_json::from_str::<serde_json::Value>(&error.attributes_json).unwrap(),
            serde_json::json!({"provider": "openai"})
        );
    }
}
