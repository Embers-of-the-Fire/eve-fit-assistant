// Additive error envelope for the issue-redirect worker (see
// docs/dev/error-registry.md): the legacy `error` string and `details`
// diagnostic are preserved for unmigrated clients, and the registered
// ErrorID payload (`error_id`, `tag`, `attributes`) is added alongside.
// Errno is derived client-side; workers never format `[E...]` strings.
//
import { type ErrorInfo, Errors, type JsonValue } from "efa-error-ts";

export const IssueRedirectErrors = {
    /** 400: the request body was not valid JSON. */
    invalidJson: (): ErrorInfo => Errors.issueRedirectInvalidJson(),
    /** 400: the request body failed schema validation. */
    validationFailed: (): ErrorInfo => Errors.issueRedirectValidationFailed(),
    /** 500: required GitHub App configuration is missing. */
    misconfigured: (): ErrorInfo => Errors.issueRedirectMisconfigured(),
    /** 502 upstream faults and unexpected 500s share the common.unexpected identity. */
    unexpected: (): ErrorInfo => Errors.unexpected(),
};

/**
 * The additive registry identity fields for a legacy error body. Legacy
 * `details` (validation issue arrays, operator diagnostics) stay sibling
 * fields; registry attributes carry declared safe scalars only.
 */
export function registeredErrorFields(info: ErrorInfo): {
    error_id: number;
    tag: string;
    attributes: Record<string, JsonValue>;
} {
    return { error_id: info.id, tag: info.tag, attributes: info.attributes };
}
