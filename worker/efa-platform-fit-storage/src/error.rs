use efa_error::ErrorInfo;
use efa_error::factories;
use serde_json::{Value, json};

/// API error rendered as the legacy envelope `{ "error": code, "message": msg }`
/// plus the additive registry identity (`error_id`, `tag`, `attributes`).
/// `issues` (for `validation_failed`) and `latest_snapshot_hash` (for
/// `snapshot_incomplete` when the server has a completed snapshot to fall
/// back to) stay legacy sibling fields; registry attributes carry only
/// declared safe scalars, never JSON-encoded arrays.
#[derive(Debug)]
pub struct ApiError {
    pub status: u16,
    pub code: &'static str,
    pub message: String,
    // Boxed to keep `Result<_, ApiError>` below clippy's `result_large_err`
    // threshold; ErrorInfo carries a String tag and a BTreeMap of attributes.
    pub info: Box<ErrorInfo>,
    pub issues: Option<Value>,
    pub latest_snapshot_hash: Option<String>,
}

impl ApiError {
    fn new(status: u16, code: &'static str, message: impl Into<String>, info: ErrorInfo) -> Self {
        Self {
            status,
            code,
            message: message.into(),
            info: Box::new(info),
            issues: None,
            latest_snapshot_hash: None,
        }
    }

    /// 400: the request body could not be read or decoded as `FitUploadRequest`.
    pub fn malformed_request(message: impl Into<String>) -> Self {
        Self::new(
            400,
            "bad_request",
            message,
            factories::platform_fit_storage_malformed_request(),
        )
    }

    /// 400: the uploaded fit failed structural validation.
    pub fn invalid_fit_structure(message: impl Into<String>) -> Self {
        Self::new(
            400,
            "bad_request",
            message,
            factories::platform_fit_storage_invalid_fit_structure(),
        )
    }

    /// 400: the snapshot selector's hash is not a 64-character hex string.
    pub fn invalid_snapshot_hash(message: impl Into<String>) -> Self {
        Self::new(
            400,
            "bad_request",
            message,
            factories::platform_fit_storage_invalid_snapshot_hash(),
        )
    }

    /// 404: no stored fit matches the requested fit hash.
    pub fn fit_not_found(fit_hash: &str) -> Self {
        Self::new(
            404,
            "not_found",
            format!("unknown fit hash: {fit_hash}"),
            factories::platform_fit_storage_fit_not_found(fit_hash),
        )
    }

    /// 404: no route matched.
    pub fn route_not_found() -> Self {
        Self::new(
            404,
            "not_found",
            "unknown route",
            factories::platform_fit_storage_route_not_found(),
        )
    }

    /// `latest_snapshot_hash` is the server's newest completed snapshot for
    /// the requested server (same-server fallback candidate); clients use it
    /// to offer a consented retry with `allow_latest_snapshot_fallback`.
    /// Absent when the server has no completed snapshot at all.
    pub fn snapshot_incomplete(
        server_id: &str,
        snapshot_hash: &str,
        latest_snapshot_hash: Option<String>,
    ) -> Self {
        let mut err = Self::new(
            409,
            "snapshot_incomplete",
            format!("snapshot not registered: {server_id}/{snapshot_hash}"),
            factories::platform_fit_storage_snapshot_incomplete(
                server_id,
                snapshot_hash,
                latest_snapshot_hash.clone(),
            ),
        );
        err.latest_snapshot_hash = latest_snapshot_hash;
        err
    }

    /// 422: a referenced type ID has no row in the snapshot.
    pub fn unknown_type(type_id: i32) -> Self {
        Self::new(
            422,
            "unknown_type",
            format!("unknown type id: {type_id}"),
            factories::platform_fit_storage_unknown_type(type_id),
        )
    }

    /// 422: engine validation reported error-level issues. The serialized
    /// issue list stays a legacy sibling field; the registry attributes carry
    /// only the scalar summary count.
    pub fn validation_failed(issues: Value) -> Self {
        let issue_count = issues.as_array().map_or(0, |array| array.len() as u32);
        let mut err = Self::new(
            422,
            "validation_failed",
            "fit failed engine validation",
            factories::platform_fit_storage_validation_failed(issue_count),
        );
        err.issues = Some(issues);
        err
    }

    /// 500: unexpected failure. The registry identity is `common.unexpected`
    /// (1000); the raw cause stays in `message` for server-side logs and is
    /// scrubbed from the client response.
    pub fn internal(message: impl Into<String>) -> Self {
        Self::new(500, "internal", message, factories::unexpected())
    }

    /// Legacy envelope plus the additive registry identity, rendered centrally
    /// from `info`. 5xx messages carry internal detail (D1 errors, secret
    /// state); only log them server-side and return a fixed string to clients.
    pub fn body(&self) -> Value {
        let message: &str = if self.status >= 500 {
            "internal server error"
        } else {
            &self.message
        };
        let mut body = json!({
            "error": self.code,
            "message": message,
            "error_id": self.info.id,
            "tag": self.info.tag,
            "attributes": self.info.attributes,
        });
        if let Some(issues) = &self.issues {
            body["issues"] = issues.clone();
        }
        if let Some(latest_snapshot_hash) = &self.latest_snapshot_hash {
            body["latest_snapshot_hash"] = json!(latest_snapshot_hash);
        }
        body
    }
}

impl From<prost::DecodeError> for ApiError {
    fn from(err: prost::DecodeError) -> Self {
        Self::malformed_request(format!("malformed protobuf: {err}"))
    }
}

impl std::fmt::Display for ApiError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "{}: {}", self.code, self.message)
    }
}

impl std::error::Error for ApiError {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn body_is_legacy_envelope_plus_additive_identity() {
        let err = ApiError::malformed_request("malformed protobuf: x");
        let body = err.body();
        assert_eq!(err.status, 400);
        assert_eq!(body["error"], "bad_request");
        assert_eq!(body["message"], "malformed protobuf: x");
        assert_eq!(body["error_id"], 32001);
        assert_eq!(body["tag"], "platform.fit-storage.bad-request");
        assert_eq!(body["attributes"], json!({}));
    }

    #[test]
    fn validation_origins_share_the_bad_request_tag_with_distinct_ids() {
        let cases = [
            (ApiError::malformed_request("m"), 32001),
            (ApiError::invalid_fit_structure("m"), 32002),
            (ApiError::invalid_snapshot_hash("m"), 32003),
        ];
        for (err, id) in cases {
            assert_eq!(err.status, 400);
            assert_eq!(err.code, "bad_request");
            assert_eq!(err.info.id, id);
            assert_eq!(err.body()["tag"], "platform.fit-storage.bad-request");
        }
    }

    #[test]
    fn snapshot_incomplete_carries_consent_attributes_and_legacy_field() {
        let err =
            ApiError::snapshot_incomplete("tranquility", &"bb".repeat(32), Some("aa".repeat(32)));
        let body = err.body();
        assert_eq!(err.status, 409);
        assert_eq!(body["error"], "snapshot_incomplete");
        assert_eq!(body["error_id"], 32004);
        assert_eq!(body["tag"], "platform.fit-storage.snapshot-incomplete");
        assert_eq!(body["latest_snapshot_hash"], "aa".repeat(32));
        assert_eq!(body["attributes"]["server_id"], "tranquility");
        assert_eq!(body["attributes"]["snapshot_hash"], "bb".repeat(32));
        assert_eq!(body["attributes"]["latest_snapshot_hash"], "aa".repeat(32));
    }

    #[test]
    fn snapshot_incomplete_without_candidate_omits_latest_hash_everywhere() {
        let err = ApiError::snapshot_incomplete("tranquility", &"bb".repeat(32), None);
        let body = err.body();
        assert_eq!(body["error_id"], 32004);
        assert!(body.get("latest_snapshot_hash").is_none());
        assert!(body["attributes"].get("latest_snapshot_hash").is_none());
    }

    #[test]
    fn unknown_type_carries_the_type_id_attribute() {
        let err = ApiError::unknown_type(99999);
        let body = err.body();
        assert_eq!(err.status, 422);
        assert_eq!(body["error"], "unknown_type");
        assert_eq!(body["error_id"], 32005);
        assert_eq!(body["tag"], "platform.fit-storage.unknown-type");
        assert_eq!(body["attributes"]["type_id"], 99999);
    }

    #[test]
    fn validation_failed_preserves_issues_and_summarizes_the_count() {
        let issues = json!([
            {"slot_type": "High", "index": 0, "severity": "error", "kind": "PowergridExceeded"},
            {"slot_type": "Low", "index": 1, "severity": "error", "kind": "CpuExceeded"},
        ]);
        let err = ApiError::validation_failed(issues.clone());
        let body = err.body();
        assert_eq!(err.status, 422);
        assert_eq!(body["error"], "validation_failed");
        assert_eq!(body["error_id"], 32006);
        assert_eq!(body["issues"], issues);
        assert_eq!(body["attributes"]["issue_count"], 2);
        // The issues array stays a legacy sibling field; attributes hold
        // declared safe scalars only.
        assert!(body["attributes"].get("issues").is_none());
    }

    #[test]
    fn not_found_variants_have_distinct_ids_and_one_tag() {
        let err = ApiError::fit_not_found(&"ab".repeat(32));
        let body = err.body();
        assert_eq!(err.status, 404);
        assert_eq!(body["error"], "not_found");
        assert_eq!(body["error_id"], 32007);
        assert_eq!(body["tag"], "platform.fit-storage.not-found");
        assert_eq!(body["attributes"]["fit_hash"], "ab".repeat(32));

        let err = ApiError::route_not_found();
        let body = err.body();
        assert_eq!(err.status, 404);
        assert_eq!(body["error"], "not_found");
        assert_eq!(body["error_id"], 32008);
        assert_eq!(body["tag"], "platform.fit-storage.not-found");
        assert_eq!(body["attributes"], json!({}));
    }

    #[test]
    fn internal_scrubs_the_message_and_uses_the_unexpected_identity() {
        let err = ApiError::internal("D1 query failed: secret detail");
        let body = err.body();
        assert_eq!(err.status, 500);
        assert_eq!(body["error"], "internal");
        assert_eq!(body["message"], "internal server error");
        assert_eq!(body["error_id"], 1000);
        assert_eq!(body["tag"], "common.unexpected");
        assert_eq!(body["attributes"], json!({}));
        // The raw cause stays in the Display log line but never in the body.
        assert!(err.to_string().contains("secret detail"));
        assert!(!body.to_string().contains("secret detail"));
    }
}
