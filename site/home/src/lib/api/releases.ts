import { ErrorIds, ErrorInfo, type JsonValue } from "efa-error-ts";

export const RELEASE_API_URL = "https://api.efa-tech.dev/releases/artifacts";

/**
 * Error variant of the artifacts response: the legacy `error` string and
 * `channels` stay for unmigrated clients; migrated servers add the
 * registered identity (`error_id`, `tag`, `attributes`) alongside.
 */
export interface ReleaseApiError {
    ok: false;
    error: string;
    channels: string[];
    error_id?: number;
    tag?: string;
    attributes?: Record<string, JsonValue>;
}

/**
 * Decodes the registered identity from an artifacts error response,
 * accepting canonical, additive, and legacy (null) shapes.
 */
export function decodeReleaseError(body: unknown): ErrorInfo | null {
    return ErrorInfo.tryParse(body) ?? null;
}

/** `release.registry.not-found` (35002): no releases have been published yet. */
export const RELEASE_REGISTRY_NOT_FOUND_ID = ErrorIds.releaseRegistryNotFound;

/**
 * Empty-state dispatch for the download page: the exact numeric ID decides
 * for registered responses; the legacy message substring only covers
 * unmigrated servers that predate the additive identity.
 */
export function isRegistryNotFound(body: { error?: unknown }, info: ErrorInfo | null): boolean {
    if (info !== null) return info.id === RELEASE_REGISTRY_NOT_FOUND_ID;
    return typeof body.error === "string" && body.error.includes("not found");
}
