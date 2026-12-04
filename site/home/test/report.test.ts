import { ErrorInfo, Errors, formatInlineError } from "efa-error-ts";
import { afterEach, describe, expect, it, vi } from "vitest";
import { ApiError, reportErrorMessage, submitAgentFeedback } from "../src/lib/api/report.js";

afterEach(() => vi.unstubAllGlobals());

describe("report error presentation", () => {
    it.each(["en", "zh"] as const)("presents one validation summary in %s", (locale) => {
        const details = [{ path: "title", message: "raw English server validation text" }];
        const error = ApiError.fromResponse(400, {
            error: "Validation failed",
            details,
            error_id: 33002,
            tag: "issue.redirect.validation-failed",
            attributes: {},
        });
        expect(error.errors).toEqual(details);
        expect(error.details).toEqual(details);
        const message = reportErrorMessage(error, locale);
        expect(message).toBe(
            formatInlineError(new ErrorInfo(33002, "issue.redirect.validation-failed"), locale),
        );
        expect(message).toMatch(/^\[E33002\] /);
        expect(message).not.toContain(details[0].message);
        expect(message).not.toContain("Validation failed");
    });

    it.each(["en", "zh"] as const)("hides legacy diagnostics in %s", (locale) => {
        const error = ApiError.fromResponse(502, {
            error: "raw server exception",
            details: "private upstream diagnostics",
        });
        expect(error.message).toBe("raw server exception");
        expect(error.details).toBe("private upstream diagnostics");
        expect(reportErrorMessage(error, locale)).toBe(
            formatInlineError(Errors.unexpected(), locale),
        );
    });

    it.each([null, [], "raw response", { details: [null, {}, "bad"] }])(
        "handles malformed error bodies %j",
        (body) => {
            const error = ApiError.fromResponse(500, body);
            expect(error.errors).toEqual([]);
            expect(reportErrorMessage(error, "en")).toBe(
                formatInlineError(Errors.unexpected(), "en"),
            );
        },
    );

    it("uses the fallback for arbitrary exceptions", () => {
        expect(reportErrorMessage(new Error("raw client exception"), "en")).toBe(
            formatInlineError(Errors.unexpected(), "en"),
        );
    });

    it("retains legacy validation details while presenting the generic summary", () => {
        const details = [{ path: "title", message: "title is required" }];
        const error = ApiError.fromResponse(400, { error: "Validation failed", details });
        expect(error.errors).toEqual(details);
        expect(error.details).toEqual(details);
        expect(reportErrorMessage(error, "en")).toBe(formatInlineError(Errors.unexpected(), "en"));
    });
});

describe("report requests", () => {
    const payload = { language: "en", title: "Feedback", body: "Details" } as const;

    it("reserves network identity for a rejected fetch", async () => {
        vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new TypeError("offline")));
        const error = await submitAgentFeedback(payload).catch((error: unknown) => error);
        expect(error).toBeInstanceOf(ApiError);
        expect(reportErrorMessage(error, "en")).toBe(
            formatInlineError(Errors.networkUnavailable(), "en"),
        );
    });

    it.each(["not JSON", "null", "{}", '{"issue_url": 42}'])(
        "presents malformed success body %s as unexpected",
        async (body) => {
            vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(body)));
            const error = await submitAgentFeedback(payload).catch((error: unknown) => error);
            expect(error).toBeInstanceOf(ApiError);
            expect(reportErrorMessage(error, "en")).toBe(
                formatInlineError(Errors.unexpected(), "en"),
            );
        },
    );

    it("preserves successful issue replies", async () => {
        const result = { issue_url: "https://example.com/issues/42", issue_number: 42 };
        vi.stubGlobal("fetch", vi.fn().mockResolvedValue(Response.json(result, { status: 201 })));
        await expect(submitAgentFeedback(payload)).resolves.toEqual(result);
    });
});
