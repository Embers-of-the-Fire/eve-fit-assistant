// Registered-error identity tests for the public app (`/platform/internal`):
// every expected failure keeps its legacy `error` code and status and gains
// error_id/tag/attributes. Storage passthrough identities are covered by
// posts.test.ts; the root catch-all is covered by cors.test.ts.

import { env } from "cloudflare:workers";
import { ErrorIds } from "efa-error-ts";
import { beforeEach, describe, expect, it } from "vitest";
import { createAuthApp } from "../src/auth/router.ts";
import { createPublicApp } from "../src/index.ts";
import { AUTH_MOUNT_PATH, createRootApp, MOUNT_PATH } from "../src/root.ts";
import { type CapturedEmail, clearAuthState } from "./auth/helpers.ts";

const PASSWORD = "password-1234";
const POST_ID = "11111111-1111-4111-8111-111111111111";
const COMMENT_ID = "22222222-2222-4222-8222-222222222222";
const FIT_HASH = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";

interface TokenPair {
    accessToken: string;
    refreshToken: string;
    expiresIn: number;
}

interface RegisteredBody {
    error: string;
    message: string;
    error_id: number;
    tag: string;
    attributes: Record<string, unknown>;
}

function setup(options?: { env?: Record<string, unknown> }) {
    const emails: CapturedEmail[] = [];
    const root = createRootApp(
        createPublicApp(),
        createAuthApp({
            sendEmail: (_env, input) => {
                emails.push({ ...input });
                return Promise.resolve(true);
            },
        }),
    );
    const testEnv = { ...env, ...options?.env };

    const fetch = (path: string, init?: RequestInit) =>
        root.fetch(new Request(`https://api.efa-tech.dev${path}`, init), testEnv);
    const get = (path: string) => fetch(path);
    const del = (path: string, accessToken?: string) =>
        fetch(path, {
            method: "DELETE",
            headers: accessToken ? { Authorization: `Bearer ${accessToken}` } : {},
        });
    const createComment = (postId: string, body: unknown, accessToken?: string) =>
        fetch(`${MOUNT_PATH}/posts/${postId}/comments`, {
            method: "POST",
            headers: {
                "Content-Type": "application/json",
                ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {}),
            },
            body: JSON.stringify(body),
        });
    const post = (path: string, body: unknown) =>
        fetch(path, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(body),
        });

    // Signup + verify-email through the real auth mount; resolves to the
    // issued token pair.
    const register = async (email: string): Promise<TokenPair> => {
        const signup = await post(`${AUTH_MOUNT_PATH}/signup`, { email, password: PASSWORD });
        expect(signup.status).toBe(201);
        const mail = emails.findLast((m) => m.to === email && m.purpose === "verify");
        expect(mail).toBeDefined();
        const verify = await post(`${AUTH_MOUNT_PATH}/verify-email`, {
            email,
            code: mail!.code,
        });
        expect(verify.status).toBe(200);
        return (await verify.json()) as TokenPair;
    };

    return { get, del, createComment, register };
}

async function expectRegistered(
    res: Response,
    status: number,
    expected: {
        error: string;
        errorId: number;
        tag: string;
        attributes?: Record<string, unknown>;
    },
): Promise<RegisteredBody> {
    expect(res.status).toBe(status);
    const body = (await res.json()) as RegisteredBody;
    expect(body.error).toBe(expected.error);
    expect(typeof body.message).toBe("string");
    expect(body.error_id).toBe(expected.errorId);
    expect(body.tag).toBe(expected.tag);
    expect(body.attributes).toEqual(expected.attributes ?? {});
    return body;
}

async function seedPost(postId: string, authorId?: string | null): Promise<void> {
    await env.FIT_DB.prepare(
        "INSERT INTO posts (post_id, author_id, fit_hash, fit_name, description, ship_names, " +
            "ship_type_id, last_modified_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
    )
        .bind(postId, authorId ?? null, FIT_HASH, "Test Fit", "", '{"en":"Merlin"}', 12017, 42)
        .run();
}

beforeEach(async () => {
    await clearAuthState();
});

describe("bad-request identity (31001)", () => {
    it("covers query validation on the list endpoints", async () => {
        const { get } = setup();
        for (const path of [
            `${MOUNT_PATH}/posts?limit=abc`,
            `${MOUNT_PATH}/posts?cursor=garbage`,
            `${MOUNT_PATH}/posts?window=bogus`,
            `${MOUNT_PATH}/posts?shipTypeId=abc`,
            `${MOUNT_PATH}/ships?limit=abc`,
            `${MOUNT_PATH}/ships?cursor=garbage`,
            `${MOUNT_PATH}/ships?window=bogus`,
            `${MOUNT_PATH}/ships?q=${"x".repeat(101)}`,
        ]) {
            await expectRegistered(await get(path), 400, {
                error: "bad_request",
                errorId: ErrorIds.platformPublicBadRequest,
                tag: "platform.public.bad-request",
            });
        }
    });

    it("covers path validation", async () => {
        const { get, del, register } = setup();
        for (const path of [
            `${MOUNT_PATH}/posts/not-a-uuid`,
            `${MOUNT_PATH}/posts/not-a-uuid/snapshot`,
            `${MOUNT_PATH}/posts/not-a-uuid/comments`,
            `${MOUNT_PATH}/fits/not-a-hash/snapshot`,
            `${MOUNT_PATH}/fits/not-a-hash/state`,
            `${MOUNT_PATH}/ships/abc`,
        ]) {
            await expectRegistered(await get(path), 400, {
                error: "bad_request",
                errorId: ErrorIds.platformPublicBadRequest,
                tag: "platform.public.bad-request",
            });
        }
        // The delete routes authenticate before the id check.
        const pair = await register("path-validation@example.com");
        await expectRegistered(await del(`${MOUNT_PATH}/posts/not-a-uuid`, pair.accessToken), 400, {
            error: "bad_request",
            errorId: ErrorIds.platformPublicBadRequest,
            tag: "platform.public.bad-request",
        });
        await expectRegistered(
            await del(`${MOUNT_PATH}/comments/not-a-uuid`, pair.accessToken),
            400,
            {
                error: "bad_request",
                errorId: ErrorIds.platformPublicBadRequest,
                tag: "platform.public.bad-request",
            },
        );
    });

    it("covers comment body validation", async () => {
        const { createComment, register } = setup();
        await seedPost(POST_ID);
        const pair = await register("commenter@example.com");
        for (const body of [{}, { body: 42 }, { body: "   " }, { body: "x".repeat(10_001) }]) {
            await expectRegistered(await createComment(POST_ID, body, pair.accessToken), 400, {
                error: "bad_request",
                errorId: ErrorIds.platformPublicBadRequest,
                tag: "platform.public.bad-request",
            });
        }
    });
});

describe("not-found identity (31002)", () => {
    it("carries the resource kind as an attribute", async () => {
        const { get, del, createComment, register } = setup();
        await expectRegistered(await get(`${MOUNT_PATH}/posts/${POST_ID}`), 404, {
            error: "not_found",
            errorId: ErrorIds.platformPublicNotFound,
            tag: "platform.public.not-found",
            attributes: { resource: "post" },
        });
        await expectRegistered(await get(`${MOUNT_PATH}/posts/${POST_ID}/snapshot`), 404, {
            error: "not_found",
            errorId: ErrorIds.platformPublicNotFound,
            tag: "platform.public.not-found",
            attributes: { resource: "post" },
        });
        await expectRegistered(await get(`${MOUNT_PATH}/posts/${POST_ID}/comments`), 404, {
            error: "not_found",
            errorId: ErrorIds.platformPublicNotFound,
            tag: "platform.public.not-found",
            attributes: { resource: "post" },
        });
        await expectRegistered(await get(`${MOUNT_PATH}/fits/${FIT_HASH}/snapshot`), 404, {
            error: "not_found",
            errorId: ErrorIds.platformPublicNotFound,
            tag: "platform.public.not-found",
            attributes: { resource: "fit" },
        });
        await expectRegistered(await get(`${MOUNT_PATH}/fits/${FIT_HASH}/state`), 404, {
            error: "not_found",
            errorId: ErrorIds.platformPublicNotFound,
            tag: "platform.public.not-found",
            attributes: { resource: "fit" },
        });
        await expectRegistered(await get(`${MOUNT_PATH}/ships/12017`), 404, {
            error: "not_found",
            errorId: ErrorIds.platformPublicNotFound,
            tag: "platform.public.not-found",
            attributes: { resource: "ship" },
        });

        const pair = await register("missing@example.com");
        await expectRegistered(await del(`${MOUNT_PATH}/posts/${POST_ID}`, pair.accessToken), 404, {
            error: "not_found",
            errorId: ErrorIds.platformPublicNotFound,
            tag: "platform.public.not-found",
            attributes: { resource: "post" },
        });
        await expectRegistered(
            await del(`${MOUNT_PATH}/comments/${COMMENT_ID}`, pair.accessToken),
            404,
            {
                error: "not_found",
                errorId: ErrorIds.platformPublicNotFound,
                tag: "platform.public.not-found",
                attributes: { resource: "comment" },
            },
        );
        await expectRegistered(
            await createComment(POST_ID, { body: "hello" }, pair.accessToken),
            404,
            {
                error: "not_found",
                errorId: ErrorIds.platformPublicNotFound,
                tag: "platform.public.not-found",
                attributes: { resource: "post" },
            },
        );
    });
});

describe("unexpected identity (1000)", () => {
    it("wraps handler failures and keeps the wildcard CORS header", async () => {
        const brokenDb = {
            prepare: () => {
                throw new Error("d1 is down");
            },
        } as unknown as D1Database;
        const { get } = setup({ env: { FIT_DB: brokenDb } });

        const res = await get(`${MOUNT_PATH}/posts`);
        expect(res.status).toBe(500);
        expect(res.headers.get("Access-Control-Allow-Origin")).toBe("*");
        expect(await res.json()).toEqual({
            error: "internal",
            message: "internal server error",
            error_id: ErrorIds.unexpected,
            tag: "common.unexpected",
            attributes: {},
        });
    });
});

describe("forbidden identity (31003)", () => {
    it("carries the action whose qualifier check failed", async () => {
        const { del, register } = setup();
        // NULL-author tombstones are never "own", so the default role's
        // :own qualifiers fail the resource check on them.
        await seedPost(POST_ID, null);
        await env.FIT_DB.prepare(
            "INSERT INTO comments (comment_id, post_id, author_id, body) VALUES (?, ?, NULL, ?)",
        )
            .bind(COMMENT_ID, POST_ID, "seeded")
            .run();
        const pair = await register("stranger@example.com");

        await expectRegistered(await del(`${MOUNT_PATH}/posts/${POST_ID}`, pair.accessToken), 403, {
            error: "forbidden",
            errorId: ErrorIds.platformPublicForbidden,
            tag: "platform.public.forbidden",
            attributes: { action: "post:delete" },
        });
        await expectRegistered(
            await del(`${MOUNT_PATH}/comments/${COMMENT_ID}`, pair.accessToken),
            403,
            {
                error: "forbidden",
                errorId: ErrorIds.platformPublicForbidden,
                tag: "platform.public.forbidden",
                attributes: { action: "comment:delete" },
            },
        );
    });
});
