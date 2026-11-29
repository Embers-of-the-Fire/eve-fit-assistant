// GENERATED CODE - DO NOT EDIT BY HAND. Regenerate with `./x generate errors`.

use crate::runtime::{ErrorDefinition, ErrorSeverity};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
#[repr(u32)]
pub enum ErrorId {
    Unexpected = 1000,
    NetworkUnavailable = 1001,
    FitImportFormatError = 12001,
    FitImportUnknownType = 12002,
    NativeEngineInitializationFailed = 20001,
    PlatformAccountInvalidCredentials = 30001,
    PlatformAccountRateLimited = 30002,
}

impl ErrorId {
    pub const UNEXPECTED: u32 = 1000;
    pub const NETWORK_UNAVAILABLE: u32 = 1001;
    pub const FIT_IMPORT_FORMAT_ERROR: u32 = 12001;
    pub const FIT_IMPORT_UNKNOWN_TYPE: u32 = 12002;
    pub const NATIVE_ENGINE_INITIALIZATION_FAILED: u32 = 20001;
    pub const PLATFORM_ACCOUNT_INVALID_CREDENTIALS: u32 = 30001;
    pub const PLATFORM_ACCOUNT_RATE_LIMITED: u32 = 30002;
}

impl TryFrom<u32> for ErrorId {
    type Error = u32;

    fn try_from(value: u32) -> Result<Self, Self::Error> {
        match value {
            1000 => Ok(Self::Unexpected),
            1001 => Ok(Self::NetworkUnavailable),
            12001 => Ok(Self::FitImportFormatError),
            12002 => Ok(Self::FitImportUnknownType),
            20001 => Ok(Self::NativeEngineInitializationFailed),
            30001 => Ok(Self::PlatformAccountInvalidCredentials),
            30002 => Ok(Self::PlatformAccountRateLimited),
            unknown => Err(unknown),
        }
    }
}

pub const ERROR_DEFINITIONS: &[ErrorDefinition] = &[
    ErrorDefinition {
        id: 1000,
        slug: "unexpected",
        tag: "common.unexpected",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 1001,
        slug: "network-unavailable",
        tag: "common.network.unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12001,
        slug: "fit-import-format-error",
        tag: "fit.import.format-error",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12002,
        slug: "fit-import-unknown-type",
        tag: "fit.import.unknown-type",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 20001,
        slug: "native-engine-initialization-failed",
        tag: "native.engine.initialization-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 30001,
        slug: "platform-account-invalid-credentials",
        tag: "platform.account.invalid-credentials",
        severity: ErrorSeverity::Error,
        http_status: Some(401),
    },
    ErrorDefinition {
        id: 30002,
        slug: "platform-account-rate-limited",
        tag: "platform.account.rate-limited",
        severity: ErrorSeverity::Warning,
        http_status: Some(429),
    },
];

pub fn error_definition_by_id(id: u32) -> Option<ErrorDefinition> {
    ERROR_DEFINITIONS
        .iter()
        .find(|definition| definition.id == id)
        .copied()
}

pub mod factories {
    use super::ErrorId;
    use crate::runtime::ErrorInfo;
    use serde_json::Value;

    pub fn unexpected() -> ErrorInfo {
        ErrorInfo::new(ErrorId::Unexpected)
    }
    pub fn network_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::NetworkUnavailable)
    }
    pub fn fit_import_format_error(line: Option<u32>) -> ErrorInfo {
        let mut error = ErrorInfo::new(ErrorId::FitImportFormatError);
        if let Some(value) = line {
            error
                .attributes
                .insert("line".to_owned(), Value::from(value));
        }
        error
    }
    pub fn fit_import_unknown_type(type_name: impl Into<String>) -> ErrorInfo {
        let mut error = ErrorInfo::new(ErrorId::FitImportUnknownType);
        error
            .attributes
            .insert("type_name".to_owned(), Value::from(type_name.into()));
        error
    }
    pub fn native_engine_initialization_failed(source: impl Into<String>) -> ErrorInfo {
        let mut error = ErrorInfo::new(ErrorId::NativeEngineInitializationFailed);
        error
            .attributes
            .insert("source".to_owned(), Value::from(source.into()));
        error
    }
    pub fn platform_account_invalid_credentials() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountInvalidCredentials)
    }
    pub fn platform_account_rate_limited(retry_after_seconds: u32) -> ErrorInfo {
        let mut error = ErrorInfo::new(ErrorId::PlatformAccountRateLimited);
        error.attributes.insert(
            "retry_after_seconds".to_owned(),
            Value::from(retry_after_seconds),
        );
        error
    }
}
