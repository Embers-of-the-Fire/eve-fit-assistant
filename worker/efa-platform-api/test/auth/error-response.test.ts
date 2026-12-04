// Unit tests for the shared additive error-envelope helper
// (src/error-response.ts): legacy fields, registered identity fields, extra
// legacy sibling fields, and status/header passthrough.

import { ErrorIds, Errors } from "efa-error-ts";
import { describe, expect, it } from "vitest";
import { registeredErrorBody, registeredErrorJson } from "../../src/error-response.ts";

describe("registeredErrorBody", () => {
    it("combines the legacy fields with the registered identity", () => {
        const body = registeredErrorBody(Errors.platformAccountOtpInvalid(), {
            status: 401,
            code: "otp_invalid",
            message: "incorrect code",
        });
        expect(body).toEqual({
            error: "otp_invalid",
            message: "incorrect code",
            error_id: ErrorIds.platformAccountOtpInvalid,
            tag: "platform.account.otp-invalid",
            attributes: {},
        });
    });

    it("carries declared scalar attributes", () => {
        const body = registeredErrorBody(
            Errors.platformAccountPermissionDenied({ action: "post:create" }),
            { status: 403, code: "forbidden", message: "permission denied" },
        );
        expect(body.attributes).toEqual({ action: "post:create" });
    });

    it("keeps legacy sibling fields without letting them override the identity", () => {
        const body = registeredErrorBody(Errors.unexpected(), {
            status: 500,
            code: "internal",
            message: "internal server error",
            extra: {
                issues: [{ field: "body", code: "too_small" }],
                error_id: 1,
                tag: "forged",
                error: "forged",
            },
        });
        // Legacy arrays stay sibling fields (never stringified into an
        // attribute), and the registered identity always wins on collision.
        expect(body.issues).toEqual([{ field: "body", code: "too_small" }]);
        expect(body.error).toBe("internal");
        expect(body.error_id).toBe(ErrorIds.unexpected);
        expect(body.tag).toBe("common.unexpected");
    });
});

describe("registeredErrorJson", () => {
    it("preserves the status and headers", async () => {
        const res = registeredErrorJson(
            Errors.platformAccountRateLimited({ retryAfterSeconds: 42 }),
            {
                status: 429,
                code: "rate_limited",
                message: "too many requests",
                headers: { "Retry-After": "42" },
            },
        );
        expect(res.status).toBe(429);
        expect(res.headers.get("Retry-After")).toBe("42");
        expect(await res.json()).toEqual({
            error: "rate_limited",
            message: "too many requests",
            error_id: ErrorIds.platformAccountRateLimited,
            tag: "platform.account.rate-limited",
            attributes: { retry_after_seconds: 42 },
        });
    });
});
