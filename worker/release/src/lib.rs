use efa_error::{ErrorId, ErrorInfo, factories};
use prost::Message;
use serde::Serialize;
use serde_json::json;
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use worker::*;

mod proto {
    include!(concat!(env!("OUT_DIR"), "/efa.v2.rs"));
}

use proto::GenerationPointer;
use proto::ReleaseIndex;

const RESOURCE_ROOT: &str = "efa/v2";
const APK_CONTENT_TYPE: &str = "application/vnd.android.package-archive";
const APPIMAGE_CONTENT_TYPE: &str = "application/vnd.appimage";
const ZIP_CONTENT_TYPE: &str = "application/zip";
const MSI_CONTENT_TYPE: &str = "application/x-msi";

#[derive(Serialize)]
struct ArtifactResponse {
    ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    artifacts: Option<HashMap<String, ArtifactInfo>>,
    channels: Vec<String>,
    #[serde(rename = "defaultChannel")]
    default_channel: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    error: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    errors: Option<HashMap<String, String>>,
    // Additive registered identity for a top-level failure (see
    // docs/dev/error-registry.md); absent on success.
    #[serde(skip_serializing_if = "Option::is_none")]
    error_id: Option<u32>,
    #[serde(skip_serializing_if = "Option::is_none")]
    tag: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    attributes: Option<serde_json::Value>,
    // Parallel structured map for partial per-channel failures; the legacy
    // string map above is retained unchanged.
    #[serde(skip_serializing_if = "Option::is_none")]
    error_details: Option<HashMap<String, serde_json::Value>>,
}

#[derive(Serialize)]
struct ArtifactInfo {
    id: String,
    version: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    android: Option<HashMap<String, VariantInfo>>,
    #[serde(skip_serializing_if = "Option::is_none")]
    linux: Option<HashMap<String, VariantInfo>>,
    #[serde(skip_serializing_if = "Option::is_none")]
    windows: Option<HashMap<String, VariantInfo>>,
}

#[derive(Serialize)]
struct VariantInfo {
    identifier: String,
    content_hash: String,
    size: i64,
    download_url: String,
}

struct RawVariantInfo {
    identifier: String,
    content_hash: String,
    size: i64,
}

struct RawArtifactInfo {
    id: String,
    version: String,
    android: Option<HashMap<String, RawVariantInfo>>,
    linux: Option<HashMap<String, RawVariantInfo>>,
    windows: Option<HashMap<String, RawVariantInfo>>,
}

fn sha256_hex(input: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(input.as_bytes());
    let result = hasher.finalize();
    result.iter().map(|b| format!("{:02x}", b)).collect()
}

fn hex_prefix_2(hash: &str) -> &str {
    &hash[..2]
}

fn blob_path(identifier: &str, content_hash: &str) -> String {
    let ident_hash = sha256_hex(identifier);
    format!(
        "{}/assets/blobs/{}/{}/{}",
        RESOURCE_ROOT,
        hex_prefix_2(&ident_hash),
        ident_hash,
        content_hash
    )
}

fn sanitize_filename_part(part: &str) -> String {
    part.chars()
        .map(|c| {
            if c.is_ascii_alphanumeric() || matches!(c, '.' | '-' | '_') {
                c
            } else {
                '-'
            }
        })
        .collect()
}

async fn read_bucket_bytes(bucket: &Bucket, path: &str) -> Result<Option<Vec<u8>>> {
    let object = match bucket.get(path).execute().await? {
        Some(o) => o,
        None => return Ok(None),
    };
    let body = object
        .body()
        .ok_or_else(|| Error::RustError(format!("object has no body: {}", path)))?;
    body.bytes().await.map(Some)
}

async fn read_bucket_json(bucket: &Bucket, path: &str) -> Result<Option<serde_json::Value>> {
    let bytes = match read_bucket_bytes(bucket, path).await? {
        Some(b) => b,
        None => return Ok(None),
    };
    serde_json::from_slice(&bytes)
        .map(Some)
        .map_err(|e| Error::RustError(format!("JSON parse error for {}: {}", path, e)))
}

async fn read_bucket_proto<T: Message + Default>(bucket: &Bucket, path: &str) -> Result<Option<T>> {
    let bytes = match read_bucket_bytes(bucket, path).await? {
        Some(b) => b,
        None => return Ok(None),
    };
    T::decode(&*bytes)
        .map(Some)
        .map_err(|e| Error::RustError(format!("protobuf decode error for {}: {}", path, e)))
}

fn add_cors(res: &mut Response) -> Result<()> {
    let headers = res.headers_mut();
    headers.set("Access-Control-Allow-Origin", "*")?;
    headers.set("Access-Control-Allow-Methods", "GET, OPTIONS")?;
    headers.set("Access-Control-Allow-Headers", "Content-Type")?;
    Ok(())
}

fn artifact_error_body(info: &ErrorInfo, msg: &str) -> ArtifactResponse {
    ArtifactResponse {
        ok: false,
        artifacts: None,
        channels: vec![],
        default_channel: String::new(),
        error: Some(msg.to_string()),
        errors: None,
        error_id: Some(info.id),
        tag: Some(info.tag.clone()),
        attributes: Some(json!(info.attributes)),
        error_details: None,
    }
}

fn artifact_error_response(info: &ErrorInfo, msg: &str, status: u16) -> Result<Response> {
    let res = Response::from_json(&artifact_error_body(info, msg))?;
    Ok(res.with_status(status))
}

/// Additive JSON failure body for the download endpoint: the legacy
/// plain-text message becomes the `error` field and the registered identity
/// (`error_id`, `tag`, `attributes`) is added alongside. Errno is derived
/// client-side and never sent on the wire.
fn json_error_body(info: &ErrorInfo, legacy_message: &str) -> serde_json::Value {
    json!({
        "ok": false,
        "error": legacy_message,
        "error_id": info.id,
        "tag": info.tag,
        "attributes": info.attributes,
    })
}

fn json_error_response(info: &ErrorInfo, legacy_message: &str, status: u16) -> Result<Response> {
    Ok(Response::from_json(&json_error_body(info, legacy_message))?.with_status(status))
}

/// Structured per-channel failure entry for the additive `error_details`
/// map, parallel to the legacy string map.
fn channel_error_detail() -> serde_json::Value {
    let info = factories::release_channel_unavailable();
    json!({
        "error_id": info.id,
        "tag": info.tag,
        "attributes": info.attributes,
    })
}

async fn fetch_channel_artifact(bucket: &Bucket, channel: &str) -> Result<Option<RawArtifactInfo>> {
    let head_meta: serde_json::Value = match read_bucket_json(
        bucket,
        &format!("{}/channels/heads/{}/metadata.json", RESOURCE_ROOT, channel),
    )
    .await?
    {
        Some(v) => v,
        None => return Ok(None),
    };

    let gen_hash = head_meta["generationHash"]
        .as_str()
        .ok_or_else(|| {
            Error::RustError(format!(
                "channel metadata missing generationHash: {}",
                channel
            ))
        })?
        .to_string();

    let pointer: GenerationPointer = read_bucket_proto(
        bucket,
        &format!("{}/channels/refs/{}/releases.pb2", RESOURCE_ROOT, gen_hash),
    )
    .await?
    .ok_or_else(|| {
        Error::RustError(format!(
            "release pointer not found for generation: {}",
            gen_hash
        ))
    })?;

    let snapshot_hash = pointer.snapshot_hash;
    if snapshot_hash.is_empty() {
        return Ok(None);
    }

    let index: ReleaseIndex = read_bucket_proto(
        bucket,
        &format!(
            "{}/assets/releases/{}/releases.pb2",
            RESOURCE_ROOT, snapshot_hash
        ),
    )
    .await?
    .ok_or_else(|| {
        Error::RustError(format!(
            "release index not found for snapshot: {}",
            snapshot_hash
        ))
    })?;

    let android = index.android.map(|arts| {
        let mut variants = HashMap::new();
        let names = ["general", "armv7", "arm64", "x64"];
        let fields: [Option<proto::AndroidArtifactVariant>; 4] =
            [Some(arts.general), arts.armv7, arts.arm64, arts.x64];
        for (i, field) in fields.iter().enumerate() {
            if let Some(v) = field {
                variants.insert(
                    names[i].to_string(),
                    RawVariantInfo {
                        identifier: v.identifier.clone(),
                        content_hash: v.content_hash.clone(),
                        size: v.size,
                    },
                );
            }
        }
        variants
    });

    let linux = index.linux.map(|arts| {
        let mut variants = HashMap::new();
        let names = ["appimage", "native"];
        let fields = [arts.appimage, arts.native];
        for (i, field) in fields.into_iter().enumerate() {
            if let Some(v) = field {
                variants.insert(
                    names[i].to_string(),
                    RawVariantInfo {
                        identifier: v.identifier.clone(),
                        content_hash: v.content_hash.clone(),
                        size: v.size,
                    },
                );
            }
        }
        variants
    });

    let windows = index.windows.map(|arts| {
        let mut variants = HashMap::new();
        let names = ["native", "installer"];
        let fields = [arts.native, arts.installer];
        for (i, field) in fields.into_iter().enumerate() {
            if let Some(v) = field {
                variants.insert(
                    names[i].to_string(),
                    RawVariantInfo {
                        identifier: v.identifier.clone(),
                        content_hash: v.content_hash.clone(),
                        size: v.size,
                    },
                );
            }
        }
        variants
    });

    Ok(Some(RawArtifactInfo {
        id: index.id,
        version: index.version,
        android,
        linux,
        windows,
    }))
}

#[event(fetch)]
async fn main(req: Request, env: Env, _ctx: Context) -> Result<Response> {
    if req.method() == Method::Options {
        let mut res = Response::empty()?;
        add_cors(&mut res)?;
        return Ok(res);
    }
    let mut res = match Router::new()
        .get_async("/releases/artifacts", |req, ctx| async move {
            handle_artifacts(req, ctx.env).await
        })
        .get_async(
            "/releases/download/:channel/:variant/:hash",
            |req, ctx| async move {
                let channel = ctx.param("channel").cloned().unwrap_or_default();
                let variant = ctx.param("variant").cloned().unwrap_or_default();
                let hash = ctx.param("hash").cloned().unwrap_or_default();
                handle_download(req, ctx.env, &channel, &variant, &hash).await
            },
        )
        .run(req, env)
        .await
    {
        Ok(res) => res,
        Err(e) => {
            // Unexpected failure: log the real cause and return a scrubbed,
            // additive JSON body instead of the internal error text.
            console_error!("release worker request failed: {e}");
            json_error_response(
                &ErrorInfo::new(ErrorId::Unexpected),
                "internal server error",
                500,
            )?
        }
    };
    add_cors(&mut res)?;
    Ok(res)
}

async fn handle_artifacts(req: Request, env: Env) -> Result<Response> {
    let bucket = match env.bucket("RELEASE_BUCKET") {
        Ok(b) => b,
        Err(e) => {
            // Configuration faults are operator-facing: log the real cause
            // and return a fixed, scrubbed message.
            console_error!("RELEASE_BUCKET binding not configured: {e}");
            return artifact_error_response(
                &factories::release_misconfigured(),
                "RELEASE_BUCKET binding not configured",
                500,
            );
        }
    };

    let origin = req.url()?.origin().ascii_serialization();

    let registry: serde_json::Value = match read_bucket_json(
        &bucket,
        &format!("{}/channels/heads/channels.json", RESOURCE_ROOT),
    )
    .await
    {
        Ok(Some(v)) => v,
        Ok(None) => {
            return artifact_error_response(
                &factories::release_registry_not_found(),
                "channel registry not found",
                404,
            );
        }
        Err(e) => {
            console_error!("failed to read channel registry: {e}");
            return artifact_error_response(
                &ErrorInfo::new(ErrorId::Unexpected),
                "failed to read channel registry",
                500,
            );
        }
    };

    let default_channel = registry["defaultChannel"]
        .as_str()
        .unwrap_or_default()
        .to_string();

    // Default-first ordering so naive `channels[0]` fallbacks land on the
    // registry default (stable once rolled out).
    let mut channels: Vec<String> = registry["channels"]
        .as_object()
        .map(|m| m.keys().cloned().collect())
        .unwrap_or_default();
    channels.sort_by_key(|ch| if *ch == default_channel { 0 } else { 1 });

    let mut artifacts = HashMap::new();
    let mut errors = HashMap::new();
    let mut error_details = HashMap::new();
    for ch in &channels {
        let raw = match fetch_channel_artifact(&bucket, ch).await {
            Ok(Some(raw)) => raw,
            Ok(None) => continue,
            Err(e) => {
                // Partial per-channel failure: the legacy string map is
                // retained and a parallel structured map carries the
                // registered identity.
                errors.insert(ch.clone(), e.to_string());
                error_details.insert(ch.clone(), channel_error_detail());
                continue;
            }
        };
        let map_variants = |variants: HashMap<String, RawVariantInfo>| {
            variants
                .into_iter()
                .map(|(name, v)| {
                    let download_url = format!(
                        "{}/releases/download/{}/{}/{}",
                        origin, ch, name, v.content_hash
                    );
                    let info = VariantInfo {
                        identifier: v.identifier,
                        content_hash: v.content_hash,
                        size: v.size,
                        download_url,
                    };
                    (name, info)
                })
                .collect()
        };
        let android = raw.android.map(map_variants);
        let linux = raw.linux.map(map_variants);
        let windows = raw.windows.map(map_variants);
        artifacts.insert(
            ch.clone(),
            ArtifactInfo {
                id: raw.id,
                version: raw.version,
                android,
                linux,
                windows,
            },
        );
    }

    let body = serde_json::to_string(&ArtifactResponse {
        ok: true,
        artifacts: Some(artifacts),
        channels,
        default_channel,
        error: None,
        errors: if errors.is_empty() {
            None
        } else {
            Some(errors)
        },
        error_id: None,
        tag: None,
        attributes: None,
        error_details: if error_details.is_empty() {
            None
        } else {
            Some(error_details)
        },
    })
    .map_err(|e| Error::RustError(format!("serialization error: {}", e)))?;
    Response::ok(body)
}

async fn handle_download(
    _req: Request,
    env: Env,
    channel: &str,
    variant: &str,
    hash: &str,
) -> Result<Response> {
    let bucket = match env.bucket("RELEASE_BUCKET") {
        Ok(b) => b,
        Err(e) => {
            console_error!("RELEASE_BUCKET binding not configured: {e}");
            return json_error_response(
                &factories::release_misconfigured(),
                "RELEASE_BUCKET binding not configured",
                500,
            );
        }
    };

    let artifact = match fetch_channel_artifact(&bucket, channel).await? {
        Some(a) => a,
        None => {
            return json_error_response(
                &factories::release_channel_not_found(channel),
                &format!("channel not found: {}", channel),
                404,
            );
        }
    };

    #[derive(Clone, Copy)]
    enum Platform {
        Android,
        AppImage,
        LinuxNative,
        WindowsNative,
        WindowsInstaller,
    }

    impl Platform {
        fn name(self) -> &'static str {
            match self {
                Platform::Android => "android",
                Platform::AppImage | Platform::LinuxNative => "linux",
                Platform::WindowsNative | Platform::WindowsInstaller => "windows",
            }
        }
    }

    // Variant names are not unique across platforms (both Linux and Windows
    // ship a `native` zip), so candidates are collected from every platform
    // and disambiguated by the content hash embedded in the URL.
    let mut candidates: Vec<(Platform, &RawVariantInfo)> = Vec::new();
    if let Some(v) = artifact.android.as_ref().and_then(|vs| vs.get(variant)) {
        candidates.push((Platform::Android, v));
    }
    if let Some(v) = artifact.linux.as_ref().and_then(|vs| vs.get(variant)) {
        candidates.push((
            match variant {
                "appimage" => Platform::AppImage,
                _ => Platform::LinuxNative,
            },
            v,
        ));
    }
    if let Some(v) = artifact.windows.as_ref().and_then(|vs| vs.get(variant)) {
        candidates.push((
            match variant {
                "installer" => Platform::WindowsInstaller,
                _ => Platform::WindowsNative,
            },
            v,
        ));
    }

    let (platform, info) = match candidates.iter().find(|(_, v)| v.content_hash == hash) {
        Some((p, v)) => (*p, *v),
        None if candidates.is_empty() => {
            return json_error_response(
                &factories::release_variant_not_found(channel, variant),
                &format!("variant not found: {}/{}", channel, variant),
                404,
            );
        }
        None => {
            let current = candidates
                .iter()
                .map(|(p, v)| format!("{}: {}", p.name(), v.content_hash))
                .collect::<Vec<_>>()
                .join(", ");
            let mut res = json_error_response(
                &factories::release_stale_content_hash(channel, variant),
                &format!(
                    "stale content hash for {}/{}: {} (current: {})",
                    channel, variant, hash, current
                ),
                404,
            )?;
            res.headers_mut().set("Cache-Control", "no-cache")?;
            return Ok(res);
        }
    };

    let path = blob_path(&info.identifier, &info.content_hash);
    let object = match bucket.get(&path).execute().await? {
        Some(o) => o,
        None => {
            return json_error_response(
                &factories::release_blob_not_found(),
                &format!("blob not found: {}", path),
                404,
            );
        }
    };

    let body = object
        .body()
        .ok_or_else(|| Error::RustError(format!("object has no body: {}", path)))?;

    let version = sanitize_filename_part(&artifact.version);
    let (content_type, filename) = match platform {
        Platform::Android => (
            APK_CONTENT_TYPE,
            format!(
                "eve-fit-assistant-{}-{}.apk",
                version,
                sanitize_filename_part(variant)
            ),
        ),
        Platform::AppImage => (
            APPIMAGE_CONTENT_TYPE,
            format!("eve-fit-assistant-{}-linux.AppImage", version),
        ),
        Platform::LinuxNative => (
            ZIP_CONTENT_TYPE,
            format!("eve-fit-assistant-{}-linux-native.zip", version),
        ),
        Platform::WindowsNative => (
            ZIP_CONTENT_TYPE,
            format!("eve-fit-assistant-{}-windows-native.zip", version),
        ),
        Platform::WindowsInstaller => (
            MSI_CONTENT_TYPE,
            format!("eve-fit-assistant-{}-windows-setup.msi", version),
        ),
    };

    let mut res = Response::from_body(body.response_body()?)?;
    let headers = res.headers_mut();
    headers.set("Content-Type", content_type)?;
    headers.set(
        "Content-Disposition",
        &format!("attachment; filename=\"{}\"", filename),
    )?;
    headers.set("Cache-Control", "public, max-age=31536000, immutable")?;
    Ok(res)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn artifact_error_body_is_legacy_shape_plus_additive_identity() {
        let body = artifact_error_body(
            &factories::release_misconfigured(),
            "RELEASE_BUCKET binding not configured",
        );
        assert_eq!(
            serde_json::to_value(&body).unwrap(),
            json!({
                "ok": false,
                "channels": [],
                "defaultChannel": "",
                "error": "RELEASE_BUCKET binding not configured",
                "error_id": 35001,
                "tag": "release.misconfigured",
                "attributes": {},
            })
        );
    }

    #[test]
    fn artifact_error_body_covers_registry_and_unexpected_identities() {
        let not_found = serde_json::to_value(artifact_error_body(
            &factories::release_registry_not_found(),
            "channel registry not found",
        ))
        .unwrap();
        assert_eq!(not_found["error_id"], 35002);
        assert_eq!(not_found["tag"], "release.registry.not-found");
        assert_eq!(not_found["error"], "channel registry not found");

        let unexpected = serde_json::to_value(artifact_error_body(
            &ErrorInfo::new(ErrorId::Unexpected),
            "failed to read channel registry",
        ))
        .unwrap();
        assert_eq!(unexpected["error_id"], 1000);
        assert_eq!(unexpected["tag"], "common.unexpected");
        assert_eq!(unexpected["attributes"], json!({}));
    }

    #[test]
    fn artifact_success_body_keeps_the_legacy_shape() {
        let mut variants = HashMap::new();
        variants.insert(
            "general".to_string(),
            VariantInfo {
                identifier: "id".to_string(),
                content_hash: "ab".repeat(32),
                size: 42,
                download_url: "https://example.com/dl".to_string(),
            },
        );
        let mut artifacts = HashMap::new();
        artifacts.insert(
            "stable".to_string(),
            ArtifactInfo {
                id: "stable".to_string(),
                version: "1.0.0".to_string(),
                android: Some(variants),
                linux: None,
                windows: None,
            },
        );
        let body = ArtifactResponse {
            ok: true,
            artifacts: Some(artifacts),
            channels: vec!["stable".to_string()],
            default_channel: "stable".to_string(),
            error: None,
            errors: None,
            error_id: None,
            tag: None,
            attributes: None,
            error_details: None,
        };
        let value = serde_json::to_value(&body).unwrap();
        let object = value.as_object().unwrap();
        // Success responses carry no error fields at all.
        assert_eq!(
            object.keys().collect::<Vec<_>>(),
            vec!["artifacts", "channels", "defaultChannel", "ok"]
        );
        assert_eq!(value["ok"], true);
        assert_eq!(value["artifacts"]["stable"]["version"], "1.0.0");
        assert_eq!(
            value["artifacts"]["stable"]["android"]["general"]["size"],
            42
        );
    }

    #[test]
    fn channel_error_detail_is_the_structured_parallel_of_the_string_map() {
        assert_eq!(
            channel_error_detail(),
            json!({
                "error_id": 35003,
                "tag": "release.channel.unavailable",
                "attributes": {},
            })
        );
    }

    #[test]
    fn partial_artifact_failure_preserves_both_maps_and_available_channels() {
        let body = ArtifactResponse {
            ok: true,
            artifacts: Some(HashMap::from([(
                "stable".to_owned(),
                ArtifactInfo {
                    id: "stable".to_owned(),
                    version: "1.0.0".to_owned(),
                    android: None,
                    linux: None,
                    windows: None,
                },
            )])),
            channels: vec!["stable".to_owned(), "testing".to_owned()],
            default_channel: "stable".to_owned(),
            error: None,
            errors: Some(HashMap::from([(
                "testing".to_owned(),
                "legacy channel diagnostic".to_owned(),
            )])),
            error_id: None,
            tag: None,
            attributes: None,
            error_details: Some(HashMap::from([(
                "testing".to_owned(),
                channel_error_detail(),
            )])),
        };
        let value = serde_json::to_value(body).unwrap();
        assert_eq!(value["ok"], true);
        assert_eq!(value["artifacts"]["stable"]["version"], "1.0.0");
        assert_eq!(value["channels"], json!(["stable", "testing"]));
        assert_eq!(value["errors"]["testing"], "legacy channel diagnostic");
        assert_eq!(value["error_details"]["testing"]["error_id"], 35003);
        assert!(value.get("error_id").is_none());
        assert!(value.get("errno").is_none());
    }

    #[test]
    fn download_error_bodies_are_additive_json() {
        let channel = serde_json::to_value(json_error_body(
            &factories::release_channel_not_found("serenity"),
            "channel not found: serenity",
        ))
        .unwrap();
        assert_eq!(
            channel,
            json!({
                "ok": false,
                "error": "channel not found: serenity",
                "error_id": 35004,
                "tag": "release.channel.not-found",
                "attributes": {"channel": "serenity"},
            })
        );

        let variant = json_error_body(
            &factories::release_variant_not_found("serenity", "general"),
            "variant not found: serenity/general",
        );
        assert_eq!(variant["error_id"], 35005);
        assert_eq!(
            variant["attributes"],
            json!({"channel": "serenity", "variant": "general"})
        );

        let stale = json_error_body(
            &factories::release_stale_content_hash("serenity", "general"),
            "stale content hash for serenity/general: 00 (current: android: ab)",
        );
        assert_eq!(stale["error_id"], 35006);
        assert_eq!(stale["tag"], "release.content-hash.stale");
        assert_eq!(
            stale["attributes"],
            json!({"channel": "serenity", "variant": "general"})
        );

        let blob = json_error_body(
            &factories::release_blob_not_found(),
            "blob not found: efa/v2/assets/blobs/ab/cd/ef",
        );
        assert_eq!(blob["error_id"], 35007);
        assert_eq!(blob["attributes"], json!({}));
    }

    #[test]
    fn download_unexpected_body_is_scrubbed() {
        let body = json_error_body(
            &ErrorInfo::new(ErrorId::Unexpected),
            "internal server error",
        );
        assert_eq!(body["error_id"], 1000);
        assert_eq!(body["tag"], "common.unexpected");
        assert_eq!(body["error"], "internal server error");
    }

    #[test]
    fn sanitize_filename_part_keeps_release_filenames_stable() {
        assert_eq!(sanitize_filename_part("1.0.0-beta.1"), "1.0.0-beta.1");
        assert_eq!(sanitize_filename_part("1.0.0 (nightly)"), "1.0.0--nightly-");
    }
}
