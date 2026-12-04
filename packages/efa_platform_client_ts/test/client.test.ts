import { ErrorIds } from "efa-error-ts";
import { describe, expect, it, vi } from "vitest";
import { AccountApiClient } from "../src/lib/client";
import { AccountApiError, legacyAccountError } from "../src/lib/errors";
import { fakeJwt } from "./helpers";

const ORIGIN = "https://api.example.test";

function jsonResponse(status: number, body: unknown, headers: Record<string, string> = {}) {
    return new Response(JSON.stringify(body), {
        status,
        headers: { "Content-Type": "application/json", ...headers },
    });
}

describe("AccountApiClient", () => {
    it("maps known legacy codes and preserves unknown codes", () => {
        const cases: Record<string, number> = {
            invalid_credentials: ErrorIds.platformAccountInvalidCredentials,
            rate_limited: ErrorIds.platformAccountRateLimited,
            bad_request: ErrorIds.platformAccountBadRequest,
            email_taken: ErrorIds.platformAccountEmailTaken,
            already_verified: ErrorIds.platformAccountAlreadyVerified,
            email_unverified: ErrorIds.platformAccountEmailUnverified,
            otp_invalid: ErrorIds.platformAccountOtpInvalid,
            otp_expired: ErrorIds.platformAccountOtpExpired,
            invalid_refresh_token: ErrorIds.platformAccountRefreshTokenInvalid,
            invalid_access_token: ErrorIds.platformAccountAccessTokenInvalid,
            stale_access_token: ErrorIds.platformAccountAccessTokenStale,
            deregister_invalid_credentials: ErrorIds.platformAccountDeregisterInvalidCredentials,
            forbidden: ErrorIds.platformAccountPermissionDenied,
        };
        for (const [code, id] of Object.entries(cases)) {
            expect(legacyAccountError(code)?.id).toBe(id);
        }
        expect(legacyAccountError("future_error")).toBeNull();
    });

    it("uses the endpoint for ambiguous legacy auth codes", async () => {
        const fetchFn = vi
            .fn()
            .mockImplementationOnce(() =>
                Promise.resolve(jsonResponse(401, { error: "invalid_token" })),
            )
            .mockImplementationOnce(() =>
                Promise.resolve(jsonResponse(401, { error: "invalid_credentials" })),
            );
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const account = (await client.account("dead").catch((e: unknown) => e)) as AccountApiError;
        expect(account.errorInfo?.id).toBe(ErrorIds.platformAccountAccessTokenInvalid);
        const deregister = (await client
            .deregister("token", "wrong")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(deregister.errorInfo?.id).toBe(ErrorIds.platformAccountDeregisterInvalidCredentials);
    });

    it("posts JSON to the auth mount and decodes the token pair", async () => {
        const fetchFn = vi.fn().mockImplementation(() =>
            Promise.resolve(
                jsonResponse(200, {
                    accessToken: fakeJwt("user-1"),
                    refreshToken: "refresh",
                    expiresIn: 900,
                }),
            ),
        );
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const pair = await client.login("a@b.c", "password123");
        expect(pair.expiresIn).toBe(900);

        const [url, init] = fetchFn.mock.calls[0] as [string, RequestInit];
        expect(url).toBe(`${ORIGIN}/platform/auth/login`);
        expect(init.method).toBe("POST");
        expect(JSON.parse(init.body as string)).toEqual({
            email: "a@b.c",
            password: "password123",
        });
    });

    it("omits an absent locale from the body and forwards a present one", async () => {
        const fetchFn = vi
            .fn()
            .mockImplementation(() => Promise.resolve(jsonResponse(200, { ok: true })));
        const client = new AccountApiClient(ORIGIN, fetchFn);

        await client.signup("a@b.c", "password123");
        expect(
            JSON.parse((fetchFn.mock.calls[0] as [string, RequestInit])[1].body as string),
        ).toEqual({
            email: "a@b.c",
            password: "password123",
        });

        await client.resetPassword("a@b.c", "zh");
        expect(
            JSON.parse((fetchFn.mock.calls[1] as [string, RequestInit])[1].body as string),
        ).toEqual({
            email: "a@b.c",
            locale: "zh",
        });
    });

    it("maps the error envelope and Retry-After header", async () => {
        const fetchFn = vi.fn().mockImplementation(() =>
            Promise.resolve(
                jsonResponse(
                    429,
                    {
                        error: "rate_limited",
                        message: "slow down",
                        error_id: ErrorIds.platformAccountRateLimited,
                        tag: "platform.account.rate-limited",
                        attributes: { retry_after_seconds: 42 },
                    },
                    { "Retry-After": "42" },
                ),
            ),
        );
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const error = await client.login("a@b.c", "password123").catch((e: unknown) => e);
        expect(error).toBeInstanceOf(AccountApiError);
        const apiError = error as AccountApiError;
        expect(apiError.statusCode).toBe(429);
        expect(apiError.code).toBe("rate_limited");
        expect(apiError.retryAfterSec).toBe(42);
        expect(apiError.errorInfo?.id).toBe(ErrorIds.platformAccountRateLimited);
        expect(apiError.errorInfo?.tag).toBe("platform.account.rate-limited");
        expect(apiError.errorInfo?.attributes.retry_after_seconds).toBe(42);
        expect(apiError.isInvalidToken).toBe(false);
        expect(apiError.transportFailure).toBe(false);
    });

    it("decodes the canonical ErrorInfo envelope", async () => {
        const fetchFn = vi.fn().mockImplementation(() =>
            Promise.resolve(
                jsonResponse(422, {
                    error: {
                        id: ErrorIds.fitImportUnknownType,
                        tag: "fit.import.unknown-type",
                        attributes: { type_name: "Heron" },
                    },
                }),
            ),
        );
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const error = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(error.statusCode).toBe(422);
        expect(error.code).toBeNull();
        expect(error.errorInfo?.id).toBe(ErrorIds.fitImportUnknownType);
        expect(error.errorInfo?.tag).toBe("fit.import.unknown-type");
        expect(error.errorInfo?.attributes.type_name).toBe("Heron");
    });

    it("lets the numeric ID win over a conflicting tag", async () => {
        const fetchFn = vi.fn().mockImplementation(() =>
            Promise.resolve(
                jsonResponse(401, {
                    error: {
                        id: ErrorIds.platformAccountInvalidCredentials,
                        tag: "fit.import.unknown-type",
                    },
                }),
            ),
        );
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const error = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(error.errorInfo?.id).toBe(ErrorIds.platformAccountInvalidCredentials);
        expect(error.errorInfo?.definition?.slug).toBe("platform-account-invalid-credentials");
    });

    it("preserves unknown IDs and attributes", async () => {
        const fetchFn = vi.fn().mockImplementation(() =>
            Promise.resolve(
                jsonResponse(500, {
                    error: "rate_limited",
                    error_id: 4294967295,
                    tag: "future.unknown",
                    attributes: { detail: "x", count: 2 },
                }),
            ),
        );
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const error = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(error.errorInfo?.id).toBe(4294967295);
        expect(error.code).toBe("rate_limited");
        expect(error.errorInfo?.tag).toBe("future.unknown");
        expect(error.errorInfo?.attributes).toEqual({ detail: "x", count: 2 });
        expect(error.errorInfo?.definition).toBeUndefined();
    });

    it("maps an undecodable error body to the unexpected ErrorInfo (1000)", async () => {
        const fetchFn = vi.fn().mockImplementation(() =>
            Promise.resolve(
                new Response("<html>Bad Gateway</html>", {
                    status: 502,
                    headers: { "Content-Type": "text/html" },
                }),
            ),
        );
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const error = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(error.statusCode).toBe(502);
        expect(error.code).toBeNull();
        expect(error.errorInfo?.id).toBe(ErrorIds.unexpected);
        expect(error.transportFailure).toBe(false);
    });

    it("maps an empty success body to the unexpected ErrorInfo (1000)", async () => {
        const fetchFn = vi
            .fn()
            .mockImplementation(() => Promise.resolve(new Response("", { status: 200 })));
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const error = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(error.statusCode).toBeNull();
        expect(error.message).toBe("empty response body");
        expect(error.errorInfo?.id).toBe(ErrorIds.unexpected);
        expect(error.transportFailure).toBe(false);
    });

    it("flags invalid_token and email_unverified", async () => {
        const fetchFn = vi
            .fn()
            .mockImplementationOnce(() =>
                Promise.resolve(jsonResponse(401, { error: "invalid_token" })),
            )
            .mockImplementationOnce(() =>
                Promise.resolve(jsonResponse(403, { error: "email_unverified" })),
            );
        const client = new AccountApiClient(ORIGIN, fetchFn);

        const invalid = (await client.refresh("dead").catch((e: unknown) => e)) as AccountApiError;
        expect(invalid.isInvalidToken).toBe(true);
        expect(invalid.errorInfo?.id).toBe(ErrorIds.platformAccountRefreshTokenInvalid);

        const unverified = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(unverified.isEmailUnverified).toBe(true);
        expect(unverified.isInvalidToken).toBe(false);
        expect(unverified.errorInfo?.id).toBe(ErrorIds.platformAccountEmailUnverified);
    });

    it("enriches legacy rate-limit and forbidden errors with required attributes", async () => {
        const fetchFn = vi
            .fn()
            .mockImplementationOnce(() =>
                Promise.resolve(
                    jsonResponse(429, { error: "rate_limited" }, { "retry-after": "42" }),
                ),
            )
            .mockImplementationOnce(() =>
                Promise.resolve(jsonResponse(403, { error: "forbidden" })),
            );
        const client = new AccountApiClient(ORIGIN, fetchFn);

        const limited = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(limited.errorInfo?.id).toBe(ErrorIds.platformAccountRateLimited);
        expect(limited.errorInfo?.attributes.retry_after_seconds).toBe(42);

        const forbidden = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(forbidden.errorInfo?.id).toBe(ErrorIds.platformAccountPermissionDenied);
        expect(forbidden.errorInfo?.attributes.action).toBe("unknown");
    });

    it("maps network failures to a status-less transport error", async () => {
        const fetchFn = vi.fn().mockRejectedValue(new TypeError("fetch failed"));
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const error = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(error).toBeInstanceOf(AccountApiError);
        expect(error.statusCode).toBeNull();
        expect(error.code).toBeNull();
        expect(error.transportFailure).toBe(true);
        expect(error.errorInfo?.id).toBe(ErrorIds.networkUnavailable);
    });

    it("sends the bearer token for deregister", async () => {
        const fetchFn = vi
            .fn()
            .mockImplementation(() => Promise.resolve(jsonResponse(200, { ok: true })));
        const client = new AccountApiClient(ORIGIN, fetchFn);
        await client.deregister("the-access-token", "password123");
        const [, init] = fetchFn.mock.calls[0] as [string, RequestInit];
        expect((init.headers as Record<string, string>).Authorization).toBe(
            "Bearer the-access-token",
        );
    });

    it("sends the bearer token for account and decodes the account info", async () => {
        const fetchFn = vi.fn().mockImplementation(() =>
            Promise.resolve(
                jsonResponse(200, {
                    userId: "u-1",
                    email: "a@b.c",
                    roles: ["user"],
                    permissions: ["post:create", "post:delete:own"],
                }),
            ),
        );
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const info = await client.account("the-access-token");
        const [url, init] = fetchFn.mock.calls[0] as [string, RequestInit];
        expect(url).toBe(`${ORIGIN}/platform/auth/account`);
        expect((init.headers as Record<string, string>).Authorization).toBe(
            "Bearer the-access-token",
        );
        expect(info).toEqual({
            userId: "u-1",
            email: "a@b.c",
            roles: ["user"],
            permissions: ["post:create", "post:delete:own"],
        });
    });

    it("rejects a malformed account info body as a local parsing failure", async () => {
        const fetchFn = vi
            .fn()
            .mockImplementation(() => Promise.resolve(jsonResponse(200, { userId: 1 })));
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const error = (await client
            .account("the-access-token")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(error).toBeInstanceOf(AccountApiError);
        expect(error.statusCode).toBeNull();
        expect(error.transportFailure).toBe(false);
        expect(error.errorInfo?.id).toBe(ErrorIds.unexpected);
    });

    it("rejects a malformed token pair body as a local parsing failure", async () => {
        const fetchFn = vi
            .fn()
            .mockImplementation(() => Promise.resolve(jsonResponse(200, { accessToken: 1 })));
        const client = new AccountApiClient(ORIGIN, fetchFn);
        const error = (await client
            .login("a@b.c", "password123")
            .catch((e: unknown) => e)) as AccountApiError;
        expect(error).toBeInstanceOf(AccountApiError);
        expect(error.statusCode).toBeNull();
        expect(error.transportFailure).toBe(false);
        expect(error.errorInfo?.id).toBe(ErrorIds.unexpected);
    });
});
