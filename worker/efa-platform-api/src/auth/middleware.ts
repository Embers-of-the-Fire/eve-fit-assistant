// Access-token middleware for the auth sub-app: verifies the Bearer access
// JWT (signature plus iat/exp with clock skew, via the token codec in
// tokens.ts) and publishes the claims as a Hono context variable, so route
// handlers never verify tokens manually. Handlers read the claims back with
// getAuthClaims.

import { Errors } from "efa-error-ts";
import type { Context, Env, MiddlewareHandler } from "hono";
import { registeredErrorJson } from "../error-response.ts";
import { getUserById, type UserRow } from "./store.ts";
import { type AccessTokenClaims, verifyAccessToken } from "./tokens.ts";

declare module "hono" {
    interface ContextVariableMap {
        // Verified access-token claims; set by requireAccessToken.
        authClaims?: AccessTokenClaims;
        // The verified account row; set by requireActiveAccount.
        authUser?: UserRow;
    }
}

export interface RequireAccessTokenOptions<E extends Env> {
    // Static secret, or a resolver reading it from the request bindings so
    // missing configuration is reported per request (500) like the inline
    // checks did.
    secret: string | ((c: Context<E>) => string | null | undefined);
    // Optional post-verification hook, e.g. a D1 token_version check.
    // Returning a Response short-circuits the request with it.
    validateClaims?: (c: Context<E>, claims: AccessTokenClaims) => Promise<Response | undefined>;
}

export function requireAccessToken<E extends Env>(
    options: RequireAccessTokenOptions<E>,
): MiddlewareHandler<E> {
    return async (c, next) => {
        const secret = typeof options.secret === "function" ? options.secret(c) : options.secret;
        if (!secret) {
            console.error("AUTH_TOKEN_SECRET is not set");
            return registeredErrorJson(Errors.unexpected(), {
                status: 500,
                code: "internal",
                message: "internal server error",
            });
        }
        const header = c.req.header("Authorization") ?? "";
        const token = header.startsWith("Bearer ") ? header.slice("Bearer ".length) : null;
        const claims = token === null ? null : await verifyAccessToken(secret, token);
        if (!claims) {
            return registeredErrorJson(Errors.platformAccountAccessTokenInvalid(), {
                status: 401,
                code: "invalid_token",
                message: "missing or invalid access token",
            });
        }
        c.set("authClaims", claims);
        const rejection = await options.validateClaims?.(c, claims);
        if (rejection) {
            return rejection;
        }
        await next();
    };
}

// The verified claims of the current request. Only callable in handlers
// guarded by requireAccessToken.
export function getAuthClaims(c: Context): AccessTokenClaims {
    const claims = c.get("authClaims");
    if (!claims) {
        throw new Error("getAuthClaims called without requireAccessToken");
    }
    return claims;
}

// Ready-made validateClaims for routes that need the account row: re-reads
// the user and rejects deregistered/absent accounts and tokens issued before
// a token_version bump, then publishes the row as the authUser context
// variable for downstream guards (requirePermission) and handlers.
export async function requireActiveAccount<E extends { Bindings: { FIT_DB: D1Database } }>(
    c: Context<E>,
    claims: AccessTokenClaims,
): Promise<Response | undefined> {
    const user = await getUserById(c.env.FIT_DB, claims.sub);
    if (user?.status !== "active" || user.token_version !== claims.tv) {
        return registeredErrorJson(Errors.platformAccountAccessTokenStale(), {
            status: 401,
            code: "invalid_token",
            message: "missing or invalid access token",
        });
    }
    c.set("authUser", user);
}

// The verified account row of the current request. Only callable downstream
// of requireActiveAccount.
export function getAuthUser(c: Context): UserRow {
    const user = c.get("authUser");
    if (!user) {
        throw new Error("getAuthUser called without requireActiveAccount");
    }
    return user;
}
