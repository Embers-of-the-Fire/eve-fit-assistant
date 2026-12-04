use thiserror::Error;

/// The configuration value that failed validation. Classified so the FRB
/// boundary can attach a safe, canonical attribute to its structured error
/// without parsing message text; the crate itself stays free of any
/// registry/wire concerns (the bridge owns the token mapping).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ConfigField {
    ApiKey,
    Model,
    ProxyUrl,
}

impl std::fmt::Display for ConfigField {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        let name = match self {
            Self::ApiKey => "api key",
            Self::Model => "model",
            Self::ProxyUrl => "proxy url",
        };
        formatter.write_str(name)
    }
}

#[derive(Debug, Error)]
pub enum ChatError {
    #[error("invalid config ({field}): {message}")]
    InvalidConfig { field: ConfigField, message: String },

    #[error("client error: {0}")]
    Client(String),

    #[error("completion error: {0}")]
    Completion(String),

    #[error("stream error: {0}")]
    Stream(String),

    #[error("model listing error: {0}")]
    ModelListing(String),
}
