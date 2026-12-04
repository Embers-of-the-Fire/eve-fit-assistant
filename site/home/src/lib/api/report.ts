import {
    ErrorInfo,
    type ErrorLocale,
    Errors,
    formatInlineError,
    type JsonValue,
} from "efa-error-ts";

export type Platform = "Android" | "iOS" | "Web" | "Windows 10/11" | "Linux" | "Other";
export type Language = "en" | "zh";

export interface BugReportPayload {
    language: Language;
    title: string;
    summary: string;
    steps: string;
    expected: string;
    actual: string;
    platform: Platform;
    version?: string;
    logs?: string;
    labels?: string[];
}

export interface FeatureRequestPayload {
    language: Language;
    title: string;
    problem: string;
    proposal: string;
    impact: string;
    alternatives?: string;
    extra?: string;
    labels?: string[];
}

export interface AgentFeedbackPayload {
    language: Language;
    title: string;
    body: string;
    labels?: string[];
}

export interface PlatformFeedbackPayload {
    language: Language;
    title: string;
    body: string;
    labels?: string[];
}

export interface IssueResult {
    issue_url: string;
    issue_number: number;
}

export interface ValidationError {
    path: string;
    message: string;
}

export interface ErrorResponse {
    error: string;
    details?: ValidationError[] | string;
    // Additive registered identity (see docs/dev/error-registry.md); absent
    // on replies from unmigrated deployments.
    error_id?: number;
    tag?: string;
    attributes?: Record<string, JsonValue>;
}

const BASE_URL = "https://api.efa-tech.dev/issue-redirect";

export class ApiError extends Error {
    status: number;
    errors: ValidationError[];
    /** Legacy diagnostics retained for adapter consumers, never primary UI copy. */
    details: unknown;
    /**
     * Registered error identity decoded from the additive envelope. Null for
     * legacy replies without one; unknown IDs still decode (the registry
     * presentation falls back to the generic unexpected content).
     */
    errorInfo: ErrorInfo | null;

    constructor(
        message: string,
        status: number,
        errors: ValidationError[] = [],
        errorInfo: ErrorInfo | null = null,
        details: unknown = undefined,
    ) {
        super(message);
        this.name = "ApiError";
        this.status = status;
        this.errors = errors;
        this.errorInfo = errorInfo;
        this.details = details;
    }

    static fromResponse(status: number, body: unknown): ApiError {
        const record =
            typeof body === "object" && body !== null ? (body as Record<string, unknown>) : {};
        const details = record.details;
        const errors = Array.isArray(details)
            ? details.filter(
                  (detail): detail is ValidationError =>
                      typeof detail === "object" &&
                      detail !== null &&
                      typeof detail.path === "string" &&
                      typeof detail.message === "string",
              )
            : [];
        return new ApiError(
            typeof record.error === "string" ? record.error : "Malformed response",
            status,
            errors,
            ErrorInfo.tryParse(body) ?? null,
            details,
        );
    }

    /** `[E<id>] <localized short>` for a registered failure, else null. */
    inlineMessage(locale: ErrorLocale): string | null {
        return this.errorInfo === null ? null : formatInlineError(this.errorInfo, locale);
    }
}

/**
 * Display text for a failed submission: the errno inline message for
 * registered failures, and the generic unexpected error for everything else.
 * Raw server text (legacy `error` strings, validation detail messages) is
 * diagnostic compatibility data and is never the primary UI copy.
 */
export function reportErrorMessage(error: unknown, locale: ErrorLocale): string {
    if (error instanceof ApiError) {
        const inline = error.inlineMessage(locale);
        if (inline !== null) return inline;
    }
    return formatInlineError(Errors.unexpected(), locale);
}

async function post<T>(endpoint: string, body: unknown): Promise<T> {
    let res: Response;
    try {
        res = await fetch(`${BASE_URL}${endpoint}`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(body),
        });
    } catch {
        // Actual transport failure: the request never reached the service.
        throw new ApiError("Network error", 0, [], Errors.networkUnavailable());
    }

    let json: unknown;
    try {
        json = await res.json();
    } catch {
        // A malformed (non-JSON) response body is unexpected, not transport.
        throw new ApiError("Malformed response", res.status, [], Errors.unexpected());
    }

    if (!res.ok) {
        throw ApiError.fromResponse(res.status, json);
    }

    if (
        typeof json !== "object" ||
        json === null ||
        !("issue_url" in json) ||
        typeof json.issue_url !== "string" ||
        !("issue_number" in json) ||
        typeof json.issue_number !== "number"
    ) {
        throw new ApiError("Malformed response", res.status, [], Errors.unexpected());
    }

    return json as T;
}

export function submitBugReport(payload: BugReportPayload): Promise<IssueResult> {
    return post<IssueResult>("/bug-report", payload);
}

export function submitFeatureRequest(payload: FeatureRequestPayload): Promise<IssueResult> {
    return post<IssueResult>("/feature-request", payload);
}

export function submitAgentFeedback(payload: AgentFeedbackPayload): Promise<IssueResult> {
    return post<IssueResult>("/agent-feedback", payload);
}

export function submitPlatformFeedback(payload: PlatformFeedbackPayload): Promise<IssueResult> {
    return post<IssueResult>("/platform-feedback", payload);
}
