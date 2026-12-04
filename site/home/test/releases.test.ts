import { formatInlineError } from "efa-error-ts";
import { describe, expect, it } from "vitest";
import {
    decodeReleaseError,
    isRegistryNotFound,
    RELEASE_REGISTRY_NOT_FOUND_ID,
} from "../src/lib/api/releases.js";

describe("decodeReleaseError", () => {
    it("decodes the additive envelope and keeps the exact errno", () => {
        const info = decodeReleaseError({
            ok: false,
            error: "channel registry not found",
            channels: [],
            error_id: 35002,
            tag: "release.registry.not-found",
            attributes: {},
        });
        expect(info?.id).toBe(35002);
        expect(formatInlineError(info!, "en")).toMatch(/^\[E35002\] /);
        expect(formatInlineError(info!, "zh")).toMatch(/^\[E35002\] /);
    });

    it("decodes the canonical envelope", () => {
        const info = decodeReleaseError({
            ok: false,
            error: {
                id: 35004,
                tag: "release.channel.not-found",
                attributes: { channel: "serenity" },
            },
            channels: [],
        });
        expect(info?.id).toBe(35004);
        expect(info?.attributes).toEqual({ channel: "serenity" });
    });

    it("returns null for legacy responses without an identity", () => {
        expect(
            decodeReleaseError({ ok: false, error: "channel registry not found", channels: [] }),
        ).toBeNull();
    });
});

describe("isRegistryNotFound", () => {
    it("dispatches on the exact numeric ID for registered responses", () => {
        const notFound = decodeReleaseError({
            error_id: RELEASE_REGISTRY_NOT_FOUND_ID,
            tag: "release.registry.not-found",
            attributes: {},
        });
        expect(isRegistryNotFound({ error: "channel registry not found" }, notFound)).toBe(true);

        // A different registered failure must not fall into the empty state,
        // even if its legacy message contains the substring.
        const misconfigured = decodeReleaseError({
            error_id: 35001,
            tag: "release.misconfigured",
            attributes: {},
        });
        expect(isRegistryNotFound({ error: "channel registry not found" }, misconfigured)).toBe(
            false,
        );
    });

    it("falls back to the legacy substring only for unmigrated servers", () => {
        expect(isRegistryNotFound({ error: "channel registry not found" }, null)).toBe(true);
        expect(isRegistryNotFound({ error: "internal server error" }, null)).toBe(false);
        expect(isRegistryNotFound({}, null)).toBe(false);
    });
});
