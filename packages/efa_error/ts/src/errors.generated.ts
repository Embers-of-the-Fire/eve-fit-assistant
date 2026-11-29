// GENERATED CODE - DO NOT EDIT BY HAND. Regenerate with `./x generate errors`.
import { type ErrorDefinition, ErrorInfo } from "./runtime";

export const errorDefinitions: readonly ErrorDefinition[] = [
    {
        id: 1000,
        slug: "unexpected",
        tag: "common.unexpected",
        severity: "error",
        manualId: "reference/errors/1000",
        attributes: [],
        content: {
            en: {
                title: "Something went wrong",
                short: "The operation could not be completed. Try again or view the error details.",
            },
            zh: { title: "出现问题", short: "操作未能完成。请重试，或查看错误详情。" },
        },
    },
    {
        id: 1001,
        slug: "network-unavailable",
        tag: "common.network.unavailable",
        severity: "error",
        manualId: "reference/errors/1001",
        attributes: [],
        content: {
            en: {
                title: "Network unavailable",
                short: "The service could not be reached. Check your connection and try again.",
            },
            zh: { title: "网络不可用", short: "无法连接服务。请检查网络连接后重试。" },
        },
    },
    {
        id: 12001,
        slug: "fit-import-format-error",
        tag: "fit.import.format-error",
        severity: "error",
        manualId: "reference/errors/12001",
        attributes: [
            {
                name: "line",
                type: "uint32",
                optional: true,
                description: {
                    en: "The one-based input line at which format detection failed, when known.",
                    zh: "已知格式检测失败位置的一基行号。",
                },
            },
        ],
        content: {
            en: {
                title: "Unsupported fit format",
                short: "The text is not a supported fit format. Paste an EFA or EFT fit and try again.",
            },
            zh: {
                title: "不支持的配装格式",
                short: "文本不是受支持的配装格式。请粘贴 EFA 或 EFT 配装后重试。",
            },
        },
    },
    {
        id: 12002,
        slug: "fit-import-unknown-type",
        tag: "fit.import.unknown-type",
        severity: "error",
        manualId: "reference/errors/12002",
        attributes: [
            {
                name: "type_name",
                type: "string",
                optional: false,
                description: {
                    en: "The unresolved type name from the imported fit.",
                    zh: "导入配装中无法解析的物品名称。",
                },
            },
        ],
        content: {
            en: {
                title: "Unknown item type",
                short: "The fit contains an unknown item: {type_name}. Update the game data and try again.",
            },
            zh: {
                title: "未知物品类型",
                short: "配装包含未知物品：{type_name}。请更新游戏数据后重试。",
            },
        },
    },
    {
        id: 20001,
        slug: "native-engine-initialization-failed",
        tag: "native.engine.initialization-failed",
        severity: "error",
        manualId: "reference/errors/20001",
        attributes: [
            {
                name: "source",
                type: "string",
                optional: false,
                description: {
                    en: "The native initialization input kind, either files or bytes.",
                    zh: "原生初始化输入类型，为文件或字节数据。",
                },
            },
        ],
        content: {
            en: {
                title: "Fitting engine unavailable",
                short: "The native fitting engine could not read its game data. Update the data and retry.",
            },
            zh: {
                title: "配装引擎不可用",
                short: "原生配装引擎无法读取游戏数据。请更新数据后重试。",
            },
        },
    },
    {
        id: 30001,
        slug: "platform-account-invalid-credentials",
        tag: "platform.account.invalid-credentials",
        severity: "error",
        httpStatus: 401,
        manualId: "reference/errors/30001",
        attributes: [],
        content: {
            en: {
                title: "Sign-in failed",
                short: "The email address or password is incorrect. Check your credentials and try again.",
            },
            zh: { title: "登录失败", short: "邮箱地址或密码不正确。请检查登录信息后重试。" },
        },
    },
    {
        id: 30002,
        slug: "platform-account-rate-limited",
        tag: "platform.account.rate-limited",
        severity: "warning",
        httpStatus: 429,
        manualId: "reference/errors/30002",
        attributes: [
            {
                name: "retry_after_seconds",
                type: "uint32",
                optional: false,
                description: {
                    en: "The number of seconds the client should wait before retrying.",
                    zh: "客户端在重试之前应等待的秒数。",
                },
            },
        ],
        content: {
            en: {
                title: "Too many attempts",
                short: "Too many requests were made. Try again in {retry_after_seconds} seconds.",
            },
            zh: {
                title: "尝试次数过多",
                short: "请求次数过多。请在 {retry_after_seconds} 秒后重试。",
            },
        },
    },
];

export function errorDefinitionById(id: number): ErrorDefinition | undefined {
    return errorDefinitions.find((definition) => definition.id === id);
}

export const ErrorIds = {
    unexpected: 1000,
    networkUnavailable: 1001,
    fitImportFormatError: 12001,
    fitImportUnknownType: 12002,
    nativeEngineInitializationFailed: 20001,
    platformAccountInvalidCredentials: 30001,
    platformAccountRateLimited: 30002,
} as const;

export const Errors = {
    unexpected: (): ErrorInfo => new ErrorInfo(ErrorIds.unexpected, "common.unexpected", {}),
    networkUnavailable: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.networkUnavailable, "common.network.unavailable", {}),
    fitImportFormatError: ({ line }: { line?: number } = {}): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportFormatError, "fit.import.format-error", {
            ...(line === undefined ? {} : { line: line }),
        }),
    fitImportUnknownType: ({ typeName }: { typeName: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportUnknownType, "fit.import.unknown-type", {
            type_name: typeName,
        }),
    nativeEngineInitializationFailed: ({ source }: { source: string }): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.nativeEngineInitializationFailed,
            "native.engine.initialization-failed",
            {
                source: source,
            },
        ),
    platformAccountInvalidCredentials: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformAccountInvalidCredentials,
            "platform.account.invalid-credentials",
            {},
        ),
    platformAccountRateLimited: ({ retryAfterSeconds }: { retryAfterSeconds: number }): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformAccountRateLimited, "platform.account.rate-limited", {
            retry_after_seconds: retryAfterSeconds,
        }),
};
