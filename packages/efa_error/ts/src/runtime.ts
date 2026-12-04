import { ErrorIds, errorDefinitionById } from "./errors.generated";

export type ErrorSeverity = "info" | "warning" | "error";
export type ErrorAttributeType = "string" | "boolean" | "int32" | "uint32" | "number";
export type ErrorLocale = "en" | "zh";
export type JsonValue =
    | null
    | boolean
    | number
    | string
    | JsonValue[]
    | { [key: string]: JsonValue };

export interface ErrorLocalizedContent {
    readonly title: string;
    readonly short: string;
}

export interface ErrorAttributeDefinition {
    readonly name: string;
    readonly type: ErrorAttributeType;
    readonly optional: boolean;
    readonly description: Readonly<Record<ErrorLocale, string>>;
}

export interface ErrorDefinition {
    readonly id: number;
    readonly slug: string;
    readonly tag: string;
    readonly severity: ErrorSeverity;
    readonly httpStatus?: number;
    readonly attributes: readonly ErrorAttributeDefinition[];
    readonly content: Readonly<Record<ErrorLocale, ErrorLocalizedContent>>;
    readonly manualId: string;
}

export interface ErrorPayload {
    readonly id: number;
    readonly tag: string;
    readonly attributes: Readonly<Record<string, JsonValue>>;
}

export interface ErrorEnvelope {
    readonly error: ErrorPayload;
}

/** A concrete error instance. The numeric ID is authoritative; the tag is metadata. */
export class ErrorInfo extends Error {
    readonly id: number;
    readonly tag: string;
    readonly attributes: Readonly<Record<string, JsonValue>>;

    constructor(id: number, tag: string, attributes: Readonly<Record<string, JsonValue>> = {}) {
        super(`EFA error ${id} (${tag})`);
        this.name = "ErrorInfo";
        this.id = id;
        this.tag = tag;
        this.attributes = attributes;
    }

    get definition(): ErrorDefinition | undefined {
        return errorDefinitionById(this.id);
    }

    toJSON(): ErrorPayload {
        return { id: this.id, tag: this.tag, attributes: this.attributes };
    }

    toEnvelope(): ErrorEnvelope {
        return { error: this.toJSON() };
    }

    /** Decodes the canonical envelope without rejecting IDs unknown to this build. */
    static tryParse(value: unknown): ErrorInfo | undefined {
        try {
            const decoded = typeof value === "string" ? JSON.parse(value) : value;
            if (!isRecord(decoded)) return undefined;
            const payload = isRecord(decoded.error)
                ? decoded.error
                : typeof decoded.error_id === "number" && typeof decoded.tag === "string"
                  ? decoded
                  : undefined;
            if (payload === undefined) return undefined;
            const id = isRecord(decoded.error) ? payload.id : payload.error_id;
            if (typeof id !== "number" || !Number.isInteger(id)) return undefined;
            if (typeof payload.tag !== "string") return undefined;
            if (payload.attributes !== undefined && !isRecord(payload.attributes)) return undefined;
            const attributes = (payload.attributes ?? {}) as Record<string, JsonValue>;
            return new ErrorInfo(id, payload.tag, attributes);
        } catch {
            return undefined;
        }
    }
}

export interface ResolvedErrorContent {
    readonly error: ErrorInfo;
    readonly definition: ErrorDefinition;
    readonly title: string;
    readonly short: string;
    readonly isFallback: boolean;
    readonly manualId: string;
}

/** Formats an ErrorID as its display errno: `E` plus the unpadded decimal ID. */
export function formatErrno(id: number): string {
    return `E${id}`;
}

/** Builds the required non-dialog inline presentation for a registered error. */
export function formatInlineError(error: ErrorInfo, locale: ErrorLocale = "en"): string {
    const content = resolveErrorContent(error, locale);
    return `[${formatErrno(error.id)}] ${content.short}`;
}

/** Resolves central registry content without depending on a web framework. */
export function resolveErrorContent(
    error: ErrorInfo,
    locale: ErrorLocale = "en",
): ResolvedErrorContent {
    const known = error.definition;
    const definition = known ?? errorDefinitionById(ErrorIds.unexpected);
    if (definition === undefined)
        throw new Error("error registry is missing its fallback definition");
    const localized = definition.content[locale] ?? definition.content.en;
    return {
        error,
        definition,
        title: interpolate(localized.title, error.attributes),
        short: interpolate(localized.short, error.attributes),
        isFallback: known === undefined,
        manualId: definition.manualId,
    };
}

function interpolate(template: string, attributes: Readonly<Record<string, JsonValue>>): string {
    return template.replace(/\{([a-z][a-z0-9]*(?:_[a-z0-9]+)*)\}/g, (_match, name: string) => {
        const value = attributes[name];
        return typeof value === "string" || typeof value === "number" || typeof value === "boolean"
            ? String(value)
            : "?";
    });
}

function isRecord(value: unknown): value is Record<string, unknown> {
    return typeof value === "object" && value !== null && !Array.isArray(value);
}
