import { ErrorIds, ErrorInfo, Errors, formatInlineError } from "efa-error-ts";
import { AccountApiError, type PlatformSession } from "efa-platform-client-ts";
import { afterEach, describe, expect, it, vi } from "vitest";

vi.stubGlobal("__PLATFORM_API_ORIGIN__", "");
const { fetchPosts, platformErrorInfo, platformJson, platformRequest } = await import(
    "../src/lib/api"
);
const { createComment, deleteComment, deletePost, fetchMyPosts } = await import(
    "../src/lib/account-api"
);

afterEach(() => {
    vi.unstubAllGlobals();
});

describe("public platform error boundary", () => {
    it.each([
        { error: { id: 31003, tag: "diagnostic-only", attributes: {} } },
        {
            error: "forbidden",
            message: "private server detail",
            error_id: 31003,
            tag: "diagnostic-only",
            attributes: {},
        },
    ])("preserves canonical and additive numeric identities", async (body) => {
        const failure = platformRequest(async () => Response.json(body, { status: 403 }));
        await expect(failure).rejects.toMatchObject({
            id: ErrorIds.platformPublicForbidden,
            tag: "diagnostic-only",
        });
    });

    it("keeps unknown IDs and uses registry fallback copy", async () => {
        const error = await platformRequest(async () =>
            Response.json(
                { error: { id: 4294967295, tag: "unknown", attributes: { safe: true } } },
                { status: 400 },
            ),
        ).catch(platformErrorInfo);
        expect(error).toBeInstanceOf(ErrorInfo);
        const info = error as ErrorInfo;
        expect(info.attributes).toEqual({ safe: true });
        expect(formatInlineError(info)).toMatch(/^\[E4294967295\] /);
    });

    it("maps legacy-only and malformed failures to unexpected", async () => {
        for (const response of [
            Response.json(
                { error: "forbidden", message: "private server detail" },
                { status: 403 },
            ),
            new Response("private server detail", { status: 502 }),
        ]) {
            await expect(platformRequest(async () => response)).rejects.toMatchObject({
                id: ErrorIds.unexpected,
            });
        }
    });

    it("distinguishes transport failure from malformed successful JSON", async () => {
        await expect(
            platformRequest(async () => {
                throw new TypeError("Failed to fetch");
            }),
        ).rejects.toMatchObject({ id: ErrorIds.networkUnavailable });
        await expect(platformJson(new Response("invalid"))).rejects.toMatchObject({
            id: ErrorIds.unexpected,
        });
    });

    it("preserves typed client refresh errors", async () => {
        const info = Errors.platformAccountRateLimited({ retryAfterSeconds: 30 });
        await expect(
            platformRequest(async () => {
                throw new AccountApiError(429, "rate_limited", "private", 30, false, info);
            }),
        ).rejects.toBe(info);
    });

    it("retains preview proxy routing and pagination parameters", async () => {
        const fetch = vi.fn().mockResolvedValue(Response.json({ posts: [], nextCursor: "next" }));
        vi.stubGlobal("fetch", fetch);
        await expect(
            fetchPosts("zh", { cursor: "a+b", shipTypeId: 123, window: "7d", limit: 20 }),
        ).resolves.toEqual({ posts: [], nextCursor: "next" });
        expect(fetch).toHaveBeenCalledWith(
            "/platform/internal/posts?locale=zh&limit=20&cursor=a%2Bb&shipTypeId=123&window=7d",
        );
    });
});

describe("authenticated public operations", () => {
    it("decodes producer errors for every operation without a forbidden sentinel", async () => {
        const authedFetch = vi.fn().mockImplementation(async () =>
            Response.json(
                {
                    error: "forbidden",
                    message: "private detail",
                    error_id: ErrorIds.platformPublicForbidden,
                    tag: "metadata",
                    attributes: {},
                },
                { status: 403 },
            ),
        );
        const session = { authedFetch } as unknown as PlatformSession;
        for (const operation of [
            () => fetchMyPosts(session, "en"),
            () => deletePost(session, "post"),
            () => createComment(session, "post", "body"),
            () => deleteComment(session, "comment"),
        ]) {
            await expect(operation()).rejects.toMatchObject({
                id: ErrorIds.platformPublicForbidden,
            });
        }
        expect(authedFetch).toHaveBeenCalledTimes(4);
    });

    it("accepts empty successful deletion responses", async () => {
        const authedFetch = vi
            .fn()
            .mockImplementation(async () => new Response(null, { status: 204 }));
        const session = { authedFetch } as unknown as PlatformSession;
        await expect(deletePost(session, "post")).resolves.toBeUndefined();
        await expect(deleteComment(session, "comment")).resolves.toBeUndefined();
    });
});
