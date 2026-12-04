import { describe, expect, it } from "vitest";
import {
    ErrorIds,
    ErrorInfo,
    Errors,
    errorDefinitions,
    formatErrno,
    formatInlineError,
    resolveErrorContent,
} from "../src/index";

describe("error registry", () => {
    it("keeps numeric IDs unique and sorted", () => {
        expect(new Set(errorDefinitions.map((definition) => definition.id)).size).toBe(
            errorDefinitions.length,
        );
        expect(errorDefinitions.map((definition) => definition.id)).toEqual(
            [...errorDefinitions.map((definition) => definition.id)].sort((a, b) => a - b),
        );
    });

    it("supports omitted and present optional attributes", () => {
        expect(Errors.fitImportFormatError().attributes).toEqual({});
        expect(Errors.fitImportFormatError({ line: 12 }).attributes).toEqual({ line: 12 });
    });

    it("interpolates typed attributes in both locales", () => {
        const error = Errors.fitImportUnknownType({ typeName: "Unknown module" });
        expect(resolveErrorContent(error, "en").short).toContain("Unknown module");
        expect(resolveErrorContent(error, "zh").short).toContain("Unknown module");
    });

    it("uses a fallback placeholder for non-primitive attribute values", () => {
        const error = ErrorInfo.tryParse({
            error: {
                id: ErrorIds.fitImportUnknownType,
                tag: "fit.import.unknown-type",
                attributes: { type_name: { toString: null } },
            },
        });

        expect(error).toBeDefined();
        expect(resolveErrorContent(error!).short).toContain("unknown item: ?");
    });

    it("decodes canonical and additive envelopes", () => {
        const canonical = ErrorInfo.tryParse(
            Errors.platformAccountRateLimited({ retryAfterSeconds: 30 }).toEnvelope(),
        );
        const additive = ErrorInfo.tryParse({
            error: "rate_limited",
            error_id: ErrorIds.platformAccountRateLimited,
            tag: "platform.account.rate-limited",
            attributes: { retry_after_seconds: 30 },
        });
        expect(canonical?.attributes).toEqual({ retry_after_seconds: 30 });
        expect(additive?.id).toBe(ErrorIds.platformAccountRateLimited);
        expect(resolveErrorContent(additive!).short).toContain("30 seconds");
    });

    it("formats errno and inline messages with the original unpadded ID", () => {
        const error = Errors.fitImportUnknownType({ typeName: "Unknown module" });
        const unknown = new ErrorInfo(4294967295, "future.unknown");

        expect(formatErrno(ErrorIds.unexpected)).toBe("E1000");
        expect(formatErrno(ErrorIds.fitImportUnknownType)).toBe("E12002");
        expect(formatInlineError(error)).toMatch(/^\[E12002\] The fit contains/);
        expect(formatInlineError(unknown)).toMatch(/^\[E4294967295\] /);
    });

    it("preserves unknown IDs while resolving fallback content", () => {
        const unknown = new ErrorInfo(4294967295, "future.unknown");
        const resolved = resolveErrorContent(unknown);
        expect(resolved.isFallback).toBe(true);
        expect(resolved.error.id).toBe(4294967295);
        expect(resolved.definition.id).toBe(ErrorIds.unexpected);
    });
});
