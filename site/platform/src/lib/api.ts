import { ErrorInfo, Errors } from "efa-error-ts";
import { AccountApiError, PlatformAuthRequiredError } from "efa-platform-client-ts";
import type {
    CommentsPage,
    PlatformStats,
    PostsPage,
    ShipDetail,
    ShipsPage,
    TimeWindow,
} from "./types";

// Browser islands call the platform API directly (the worker's CORS policy
// permits this site's origin); SSR frontmatter uses the PLATFORM_API service
// binding (./platform.ts). The origin is a build-time constant: preview builds
// (CLOUDFLARE_ENV=preview) use the empty origin so calls stay same-origin
// through the /platform/* proxy endpoint, everything else bakes in the
// production API origin (see astro.config.mjs).
const API_ORIGIN = __PLATFORM_API_ORIGIN__;

/** Preserve registry identity from public and typed account boundaries. */
export function platformErrorInfo(error: unknown): ErrorInfo {
    if (error instanceof ErrorInfo) return error;
    if (error instanceof AccountApiError) {
        return (
            error.errorInfo ??
            (error.transportFailure ? Errors.networkUnavailable() : Errors.unexpected())
        );
    }
    if (error instanceof PlatformAuthRequiredError)
        return Errors.platformAccountAccessTokenInvalid();
    return Errors.unexpected();
}

/** Runs one request. Session refresh/retry remains owned by PlatformSession. */
export async function platformRequest(request: () => Promise<Response>): Promise<Response> {
    let response: Response;
    try {
        response = await request();
    } catch (error) {
        if (error instanceof TypeError) throw Errors.networkUnavailable();
        throw platformErrorInfo(error);
    }
    if (!response.ok) {
        let payload: unknown;
        try {
            payload = await response.json();
        } catch {
            throw Errors.unexpected();
        }
        throw ErrorInfo.tryParse(payload) ?? Errors.unexpected();
    }
    return response;
}

export async function platformJson<T>(response: Response): Promise<T> {
    try {
        return (await response.json()) as T;
    } catch {
        throw Errors.unexpected();
    }
}

async function getJson<T>(url: string): Promise<T> {
    return platformJson<T>(await platformRequest(() => fetch(url)));
}

export function localizedName(names: Record<string, string>, locale = "en"): string {
    return names[locale] ?? names.en ?? Object.values(names)[0] ?? "";
}

export interface FetchPostsOptions {
    cursor?: string | null;
    shipTypeId?: number | null;
    window?: TimeWindow;
    limit?: number;
}

export async function fetchPosts(
    locale: string,
    options: FetchPostsOptions = {},
): Promise<PostsPage> {
    const params = new URLSearchParams({ locale });
    if (options.limit !== undefined) params.set("limit", String(options.limit));
    if (options.cursor) params.set("cursor", options.cursor);
    if (options.shipTypeId) params.set("shipTypeId", String(options.shipTypeId));
    if (options.window && options.window !== "all") params.set("window", options.window);
    return getJson<PostsPage>(`${API_ORIGIN}/platform/internal/posts?${params.toString()}`);
}

export interface FetchShipsOptions {
    q?: string | null;
    window?: TimeWindow;
    cursor?: string | null;
    limit?: number;
}

export async function fetchShips(
    locale: string,
    options: FetchShipsOptions = {},
): Promise<ShipsPage> {
    const params = new URLSearchParams({ locale });
    if (options.limit !== undefined) params.set("limit", String(options.limit));
    if (options.cursor) params.set("cursor", options.cursor);
    if (options.q) params.set("q", options.q);
    if (options.window && options.window !== "all") params.set("window", options.window);
    return getJson<ShipsPage>(`${API_ORIGIN}/platform/internal/ships?${params.toString()}`);
}

export async function fetchShip(shipTypeId: number, locale: string): Promise<ShipDetail> {
    return getJson<ShipDetail>(
        `${API_ORIGIN}/platform/internal/ships/${shipTypeId}?locale=${encodeURIComponent(locale)}`,
    );
}

export async function fetchStats(locale: string): Promise<PlatformStats> {
    return getJson<PlatformStats>(
        `${API_ORIGIN}/platform/internal/stats?locale=${encodeURIComponent(locale)}`,
    );
}

export async function fetchComments(postId: string, cursor?: string | null): Promise<CommentsPage> {
    const params = new URLSearchParams();
    if (cursor) params.set("cursor", cursor);
    const query = params.size > 0 ? `?${params.toString()}` : "";
    return getJson<CommentsPage>(
        `${API_ORIGIN}/platform/internal/posts/${postId}/comments${query}`,
    );
}
