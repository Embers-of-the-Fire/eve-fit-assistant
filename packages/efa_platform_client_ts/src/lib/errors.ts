import { type ErrorInfo, Errors } from "efa-error-ts";

/** Compatibility enrichment for known legacy platform-auth error codes. */
export function legacyAccountError(
    code: string | null,
    retryAfterSec: number | null = null,
    authPath?: string,
): ErrorInfo | null {
    switch (code) {
        case "invalid_credentials":
            return authPath === "/deregister"
                ? Errors.platformAccountDeregisterInvalidCredentials()
                : Errors.platformAccountInvalidCredentials();
        case "rate_limited":
            return Errors.platformAccountRateLimited({ retryAfterSeconds: retryAfterSec ?? 0 });
        case "bad_request":
            return Errors.platformAccountBadRequest();
        case "email_taken":
            return Errors.platformAccountEmailTaken();
        case "already_verified":
            return Errors.platformAccountAlreadyVerified();
        case "email_unverified":
            return Errors.platformAccountEmailUnverified();
        case "otp_invalid":
            return Errors.platformAccountOtpInvalid();
        case "otp_expired":
            return Errors.platformAccountOtpExpired();
        case "invalid_token":
            return authPath === "/refresh"
                ? Errors.platformAccountRefreshTokenInvalid()
                : Errors.platformAccountAccessTokenInvalid();
        case "invalid_refresh_token":
            return Errors.platformAccountRefreshTokenInvalid();
        case "invalid_access_token":
            return Errors.platformAccountAccessTokenInvalid();
        case "stale_access_token":
            return Errors.platformAccountAccessTokenStale();
        case "deregister_invalid_credentials":
            return Errors.platformAccountDeregisterInvalidCredentials();
        case "forbidden":
            return Errors.platformAccountPermissionDenied({ action: "unknown" });
        default:
            return null;
    }
}

/**
 * Error types of the platform client.
 */

/**
 * HTTP failure from the auth API; `code` is the worker's error-envelope code
 * (`invalid_credentials`, `otp_invalid`, `email_taken`, ...) when present.
 */
export class AccountApiError extends Error {
    /**
     * HTTP status, or null when no error response was decoded: either the
     * request never reached the server (see {@link transportFailure}) or the
     * response failed local parsing (empty body, malformed token pair, ...).
     */
    readonly statusCode: number | null;
    /** The worker's error-envelope code, when present. */
    readonly code: string | null;
    /** Value of the `Retry-After` header on `429 rate_limited` responses. */
    readonly retryAfterSec: number | null;
    /**
     * True only when the request never reached the server (network failure).
     * Other status-less errors are local parsing failures of a received
     * response and must not be reported as connectivity problems.
     */
    readonly transportFailure: boolean;
    /**
     * Typed registry payload: decoded from the response's canonical or
     * additive envelope with unknown IDs and attributes preserved;
     * `Errors.networkUnavailable()` (1001) for transport failures;
     * `Errors.unexpected()` (1000) for malformed/unexpected boundary
     * failures. Known legacy auth codes are enriched centrally; unknown
     * legacy-only `{error, message}` responses retain their compatibility
     * mapping in `code`/`message`.
     */
    readonly errorInfo: ErrorInfo | null;

    constructor(
        statusCode: number | null,
        code: string | null,
        message?: string,
        retryAfterSec?: number | null,
        transportFailure = false,
        errorInfo: ErrorInfo | null = null,
    ) {
        super(message ?? code ?? "account API error");
        this.name = "AccountApiError";
        this.statusCode = statusCode;
        this.code = code;
        this.retryAfterSec = retryAfterSec ?? null;
        this.transportFailure = transportFailure;
        this.errorInfo = errorInfo;
    }

    /**
     * Legacy compatibility predicate: dispatches on the HTTP status and the
     * legacy envelope code only (never on tag or message). Kept for the
     * session's refresh-rejected detection; new code should branch on
     * `errorInfo`'s numeric ID instead.
     */
    get isInvalidToken(): boolean {
        return this.statusCode === 401 || this.code === "invalid_token";
    }

    /**
     * Legacy compatibility predicate: dispatches on the legacy envelope code
     * only (never on tag or message). Kept for the login redirect to the
     * verification flow; new code should branch on `errorInfo`'s numeric ID
     * instead.
     */
    get isEmailUnverified(): boolean {
        return this.code === "email_unverified";
    }
}

/**
 * Thrown when a request needs auth but no valid session exists (never
 * logged in, refresh rejected, or the session was revoked server-side).
 * The session's `onAuthRequired` hook fires before this propagates.
 */
export class PlatformAuthRequiredError extends Error {
    constructor(message = "a valid session is required") {
        super(message);
        this.name = "PlatformAuthRequiredError";
    }
}
