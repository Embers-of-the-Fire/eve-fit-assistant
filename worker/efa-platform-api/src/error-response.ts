// Shared additive error envelope for the platform API (see
// docs/dev/error-registry.md): the legacy `error` string code and `message`
// diagnostic are preserved for unmigrated clients, and the registered
// ErrorID payload (`error_id`, `tag`, `attributes`) is added alongside.
// Errno is derived client-side; workers never format `[E...]` strings.

import type { ErrorInfo } from "efa-error-ts";

export interface RegisteredErrorInit {
    // HTTP status of the failure; each endpoint keeps its legacy status.
    status: number;
    // Legacy string code (e.g. "invalid_token"), kept for compatibility.
    code: string;
    // Legacy human-readable diagnostic. It is not the authoritative
    // localized copy; clients resolve text from the numeric error_id.
    message: string;
    // Response headers to preserve, e.g. Retry-After on 429.
    headers?: Record<string, string>;
    // Additional legacy sibling fields a consumer already uses (validation
    // `issues`, `details`, `latest_snapshot_hash`, ...). Registry attributes
    // stay declared safe scalars; arrays and other legacy shapes belong here,
    // never JSON-encoded into an attribute. The registered identity fields
    // win over colliding keys.
    extra?: Record<string, unknown>;
}

// The additive envelope body, for callers that need the fields without a
// Response (e.g. enriching or passing through an upstream failure payload).
export function registeredErrorBody(
    info: ErrorInfo,
    init: RegisteredErrorInit,
): Record<string, unknown> {
    return {
        ...init.extra,
        error: init.code,
        message: init.message,
        error_id: info.id,
        tag: info.tag,
        attributes: info.attributes,
    };
}

export function registeredErrorJson(info: ErrorInfo, init: RegisteredErrorInit): Response {
    return Response.json(registeredErrorBody(info, init), {
        status: init.status,
        headers: init.headers,
    });
}
