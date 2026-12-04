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
        id: 12003,
        slug: "fit-import-empty-input",
        tag: "fit.import.empty-input",
        severity: "error",
        manualId: "reference/errors/12003",
        attributes: [],
        content: {
            en: { title: "Nothing to import", short: "Paste fit text before importing." },
            zh: { title: "没有可导入的内容", short: "请先粘贴配装文本再导入。" },
        },
    },
    {
        id: 12004,
        slug: "fit-import-fitting-link-unsupported",
        tag: "fit.import.fitting-link-unsupported",
        severity: "error",
        manualId: "reference/errors/12004",
        attributes: [],
        content: {
            en: {
                title: "Fitting link not supported",
                short: "In-game fitting links cannot be imported yet. Export the fit as text and paste that instead.",
            },
            zh: {
                title: "暂不支持装配链接",
                short: "暂时无法导入游戏内装配链接。请将配装导出为文本后粘贴导入。",
            },
        },
    },
    {
        id: 12005,
        slug: "fit-import-efa-version-unsupported",
        tag: "fit.import.efa-version-unsupported",
        severity: "error",
        manualId: "reference/errors/12005",
        attributes: [
            {
                name: "version",
                type: "uint32",
                optional: true,
                description: {
                    en: "The payload format version declared by the imported text, when known.",
                    zh: "导入文本声明的数据格式版本（已知时）。",
                },
            },
        ],
        content: {
            en: {
                title: "Unsupported EFA version",
                short: "This EFA export uses a newer format version. Update the app and try again.",
            },
            zh: {
                title: "不支持的 EFA 版本",
                short: "该 EFA 导出使用的格式版本较新。请更新应用后重试。",
            },
        },
    },
    {
        id: 12006,
        slug: "fit-import-efa-payload-invalid",
        tag: "fit.import.efa-payload-invalid",
        severity: "error",
        manualId: "reference/errors/12006",
        attributes: [],
        content: {
            en: {
                title: "Damaged EFA export",
                short: "The EFA export is damaged or incomplete. Export the fit again and paste the complete text.",
            },
            zh: {
                title: "EFA 导出已损坏",
                short: "该 EFA 导出已损坏或不完整。请重新导出配装并粘贴完整文本。",
            },
        },
    },
    {
        id: 12007,
        slug: "fit-import-eft-invalid",
        tag: "fit.import.eft-invalid",
        severity: "error",
        manualId: "reference/errors/12007",
        attributes: [],
        content: {
            en: {
                title: "Invalid EFT text",
                short: "The EFT text is invalid or contains unsupported sections. Check the text and try again.",
            },
            zh: {
                title: "无效的 EFT 文本",
                short: "该 EFT 文本无效或包含暂不支持的段落。请检查文本后重试。",
            },
        },
    },
    {
        id: 12008,
        slug: "fit-import-ship-unavailable",
        tag: "fit.import.ship-unavailable",
        severity: "error",
        manualId: "reference/errors/12008",
        attributes: [
            {
                name: "ship_name",
                type: "string",
                optional: false,
                description: {
                    en: "The ship name from the imported fit that the game data does not contain.",
                    zh: "导入配装中当前游戏数据不含有的舰船名称。",
                },
            },
        ],
        content: {
            en: {
                title: "Ship not in game data",
                short: "The current game data does not contain the ship {ship_name}. Update the game data and try again.",
            },
            zh: {
                title: "游戏数据中没有该舰船",
                short: "当前游戏数据中没有舰船 {ship_name}。请更新游戏数据后重试。",
            },
        },
    },
    {
        id: 12009,
        slug: "fit-import-data-unavailable",
        tag: "fit.import.data-unavailable",
        severity: "error",
        manualId: "reference/errors/12009",
        attributes: [],
        content: {
            en: {
                title: "Game data not ready",
                short: "The game data needed for import is still loading. Wait for it to finish and try again.",
            },
            zh: {
                title: "游戏数据尚未就绪",
                short: "导入所需的游戏数据仍在加载。请等待加载完成后重试。",
            },
        },
    },
    {
        id: 12010,
        slug: "fit-import-killmail-empty-input",
        tag: "fit.import.killmail.empty-input",
        severity: "error",
        manualId: "reference/errors/12010",
        attributes: [],
        content: {
            en: {
                title: "Nothing to import",
                short: "Paste a killmail link, ID, or JSON before importing.",
            },
            zh: { title: "没有可导入的内容", short: "请先粘贴击毁报告链接、ID 或 JSON 再导入。" },
        },
    },
    {
        id: 12011,
        slug: "fit-import-killmail-invalid-url",
        tag: "fit.import.killmail.invalid-url",
        severity: "error",
        manualId: "reference/errors/12011",
        attributes: [],
        content: {
            en: {
                title: "Unrecognized killmail link",
                short: "The link is not a supported killboard kill URL. Paste a zKillboard kill link or a killmail ID.",
            },
            zh: {
                title: "无法识别的击毁报告链接",
                short: "该链接不是受支持的击毁报告链接。请粘贴 zKillboard 击毁链接或击毁 ID。",
            },
        },
    },
    {
        id: 12012,
        slug: "fit-import-killmail-not-found",
        tag: "fit.import.killmail.not-found",
        severity: "error",
        manualId: "reference/errors/12012",
        attributes: [
            {
                name: "killmail_id",
                type: "uint32",
                optional: false,
                description: {
                    en: "The killmail ID the killboard does not know or has not published yet.",
                    zh: "击毁报告站点未知或尚未公开的击毁 ID。",
                },
            },
        ],
        content: {
            en: {
                title: "Killmail not found",
                short: "Killmail {killmail_id} was not found. Very recent kills take a few minutes to appear; otherwise check the ID.",
            },
            zh: {
                title: "未找到击毁报告",
                short: "未找到击毁报告 {killmail_id}。刚发生的击毁需要几分钟才会公开；否则请确认 ID 是否正确。",
            },
        },
    },
    {
        id: 12013,
        slug: "fit-import-killmail-fetch-blocked",
        tag: "fit.import.killmail.fetch-blocked",
        severity: "error",
        manualId: "reference/errors/12013",
        attributes: [],
        content: {
            en: {
                title: "Killboard blocked the request",
                short: "The killboard blocked the app's request. Copy the killmail JSON from its page and import it as JSON instead.",
            },
            zh: {
                title: "击毁报告站点拦截了请求",
                short: "击毁报告站点拦截了应用的请求。请在该站点页面复制击毁报告 JSON，然后改用粘贴 JSON 导入。",
            },
        },
    },
    {
        id: 12014,
        slug: "fit-import-killmail-fetch-failed",
        tag: "fit.import.killmail.fetch-failed",
        severity: "error",
        manualId: "reference/errors/12014",
        attributes: [],
        content: {
            en: {
                title: "Killmail fetch failed",
                short: "The killboard could not return the killmail. Try again later or paste the killmail JSON instead.",
            },
            zh: {
                title: "获取击毁报告失败",
                short: "击毁报告站点未能返回该击毁报告。请稍后重试，或改为粘贴击毁报告 JSON。",
            },
        },
    },
    {
        id: 12015,
        slug: "fit-import-killmail-invalid-json",
        tag: "fit.import.killmail.invalid-json",
        severity: "error",
        manualId: "reference/errors/12015",
        attributes: [],
        content: {
            en: {
                title: "Invalid killmail JSON",
                short: "The pasted killmail JSON is invalid or incomplete. Copy the full ESI killmail JSON and try again.",
            },
            zh: {
                title: "击毁报告 JSON 无效",
                short: "粘贴的击毁报告 JSON 无效或不完整。请复制完整的 ESI 击毁报告 JSON 后重试。",
            },
        },
    },
    {
        id: 12016,
        slug: "fit-import-killmail-upstream-invalid",
        tag: "fit.import.killmail.upstream-invalid",
        severity: "error",
        manualId: "reference/errors/12016",
        attributes: [],
        content: {
            en: {
                title: "Unexpected killboard response",
                short: "The killboard returned data the app could not read. Try again later or paste the killmail JSON instead.",
            },
            zh: {
                title: "击毁报告站点响应异常",
                short: "击毁报告站点返回了无法解析的数据。请稍后重试，或改为粘贴击毁报告 JSON。",
            },
        },
    },
    {
        id: 12017,
        slug: "fit-import-killmail-ship-unavailable",
        tag: "fit.import.killmail.ship-unavailable",
        severity: "error",
        manualId: "reference/errors/12017",
        attributes: [
            {
                name: "ship_type_id",
                type: "uint32",
                optional: false,
                description: {
                    en: "The EVE type ID of the victim ship that the game data does not contain.",
                    zh: "当前游戏数据不含有的遇难舰船的 EVE 类型 ID。",
                },
            },
        ],
        content: {
            en: {
                title: "Ship not in game data",
                short: "The current game data does not contain ship type {ship_type_id}. Update the game data and try again.",
            },
            zh: {
                title: "游戏数据中没有该舰船",
                short: "当前游戏数据中没有舰船类型 {ship_type_id}。请更新游戏数据后重试。",
            },
        },
    },
    {
        id: 12018,
        slug: "fit-import-killmail-data-unavailable",
        tag: "fit.import.killmail.data-unavailable",
        severity: "error",
        manualId: "reference/errors/12018",
        attributes: [],
        content: {
            en: {
                title: "Game data not ready",
                short: "The game data needed for import is still loading. Wait for it to finish and try again.",
            },
            zh: {
                title: "游戏数据尚未就绪",
                short: "导入所需的游戏数据仍在加载。请等待加载完成后重试。",
            },
        },
    },
    {
        id: 12019,
        slug: "fit-link-invalid",
        tag: "fit.link.invalid",
        severity: "error",
        manualId: "reference/errors/12019",
        attributes: [],
        content: {
            en: {
                title: "Invalid fit link",
                short: "The fit link is invalid or uses an unsupported form. Ask for a fresh share link and try again.",
            },
            zh: {
                title: "无效的配置链接",
                short: "该配置链接无效或形式不受支持。请获取新的分享链接后重试。",
            },
        },
    },
    {
        id: 12020,
        slug: "fit-link-not-found",
        tag: "fit.link.not-found",
        severity: "error",
        manualId: "reference/errors/12020",
        attributes: [],
        content: {
            en: {
                title: "Shared fit not found",
                short: "The shared fit no longer exists on the platform. Ask the author to share it again.",
            },
            zh: {
                title: "未找到分享的配置",
                short: "该分享配置在平台上已不存在。请让作者重新分享。",
            },
        },
    },
    {
        id: 12021,
        slug: "fit-link-payload-invalid",
        tag: "fit.link.payload-invalid",
        severity: "error",
        manualId: "reference/errors/12021",
        attributes: [],
        content: {
            en: {
                title: "Damaged fit link",
                short: "The fit link payload could not be decoded. Ask for a fresh share link and try again.",
            },
            zh: {
                title: "配置链接已损坏",
                short: "无法解析该配置链接的内容。请获取新的分享链接后重试。",
            },
        },
    },
    {
        id: 12022,
        slug: "fit-link-version-unsupported",
        tag: "fit.link.version-unsupported",
        severity: "error",
        manualId: "reference/errors/12022",
        attributes: [
            {
                name: "version",
                type: "uint32",
                optional: true,
                description: {
                    en: "The payload format version declared by the link, when known.",
                    zh: "链接声明的数据格式版本（已知时）。",
                },
            },
        ],
        content: {
            en: {
                title: "Unsupported fit link version",
                short: "This fit link was created by a newer app version. Update the app and try again.",
            },
            zh: {
                title: "不支持的配置链接版本",
                short: "该配置链接来自较新的应用版本。请更新应用后重试。",
            },
        },
    },
    {
        id: 12101,
        slug: "fit-upload-data-not-ready",
        tag: "fit.upload.data-not-ready",
        severity: "error",
        manualId: "reference/errors/12101",
        attributes: [],
        content: {
            en: {
                title: "Data not ready",
                short: "The game data snapshot is not ready yet. Wait for the data update to finish and try again.",
            },
            zh: {
                title: "数据尚未就绪",
                short: "游戏数据快照尚未就绪。请等待数据更新完成后重试。",
            },
        },
    },
    {
        id: 12102,
        slug: "fit-share-load-failed",
        tag: "fit.share.load-failed",
        severity: "error",
        manualId: "reference/errors/12102",
        attributes: [],
        content: {
            en: {
                title: "Fit unavailable",
                short: "This fit could not be loaded for sharing. It may have been deleted, or its data is unreadable.",
            },
            zh: {
                title: "配置不可用",
                short: "无法加载该配置用于分享。配置可能已被删除，或数据无法读取。",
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
        id: 20002,
        slug: "chat-model-listing-failed",
        tag: "chat.model-listing.failed",
        severity: "error",
        manualId: "reference/errors/20002",
        attributes: [
            {
                name: "provider",
                type: "string",
                optional: false,
                description: {
                    en: "The chat provider kind: openai, anthropic, or deepseek.",
                    zh: "聊天提供商类型：openai、anthropic 或 deepseek。",
                },
            },
        ],
        content: {
            en: {
                title: "Model list unavailable",
                short: "The model list could not be loaded from the provider. Check the API key, base URL, and network connection, then try again.",
            },
            zh: {
                title: "模型列表不可用",
                short: "无法从提供商加载模型列表。请检查 API 密钥、Base URL 和网络连接后重试。",
            },
        },
    },
    {
        id: 20003,
        slug: "chat-model-listing-config-invalid",
        tag: "chat.config.invalid",
        severity: "error",
        manualId: "reference/errors/20003",
        attributes: [
            {
                name: "provider",
                type: "string",
                optional: false,
                description: {
                    en: "The chat provider kind: openai, anthropic, or deepseek.",
                    zh: "聊天提供商类型：openai、anthropic 或 deepseek。",
                },
            },
            {
                name: "field",
                type: "string",
                optional: true,
                description: {
                    en: "The configuration field that failed validation, when known: api_key or proxy_url.",
                    zh: "未通过验证的配置字段（已知时）：api_key 或 proxy_url。",
                },
            },
        ],
        content: {
            en: {
                title: "Invalid model list configuration",
                short: "The model list request could not be prepared. Check the API key, base URL, and proxy settings, then try again.",
            },
            zh: {
                title: "模型列表配置无效",
                short: "无法准备模型列表请求。请检查 API 密钥、Base URL 和代理设置后重试。",
            },
        },
    },
    {
        id: 20004,
        slug: "chat-session-config-invalid",
        tag: "chat.config.invalid",
        severity: "error",
        manualId: "reference/errors/20004",
        attributes: [
            {
                name: "provider",
                type: "string",
                optional: false,
                description: {
                    en: "The chat provider kind: openai, anthropic, or deepseek.",
                    zh: "聊天提供商类型：openai、anthropic 或 deepseek。",
                },
            },
            {
                name: "field",
                type: "string",
                optional: true,
                description: {
                    en: "The configuration field that failed validation, when known: api_key, model, or proxy_url.",
                    zh: "未通过验证的配置字段（已知时）：api_key、model 或 proxy_url。",
                },
            },
        ],
        content: {
            en: {
                title: "Invalid chat configuration",
                short: "The chat configuration is invalid. Check the API key, model, and proxy settings, then try again.",
            },
            zh: {
                title: "聊天配置无效",
                short: "聊天配置无效。请检查 API 密钥、模型和代理设置后重试。",
            },
        },
    },
    {
        id: 20005,
        slug: "chat-completion-failed",
        tag: "chat.completion.failed",
        severity: "error",
        manualId: "reference/errors/20005",
        attributes: [
            {
                name: "provider",
                type: "string",
                optional: false,
                description: {
                    en: "The chat provider kind: openai, anthropic, or deepseek.",
                    zh: "聊天提供商类型：openai、anthropic 或 deepseek。",
                },
            },
        ],
        content: {
            en: {
                title: "Chat request failed",
                short: "The chat request failed. Check the API key, model, base URL, and network connection, then try again.",
            },
            zh: {
                title: "聊天请求失败",
                short: "聊天请求失败。请检查 API 密钥、模型、Base URL 和网络连接后重试。",
            },
        },
    },
    {
        id: 20006,
        slug: "chat-stream-failed",
        tag: "chat.stream.failed",
        severity: "error",
        manualId: "reference/errors/20006",
        attributes: [
            {
                name: "provider",
                type: "string",
                optional: false,
                description: {
                    en: "The chat provider kind: openai, anthropic, or deepseek.",
                    zh: "聊天提供商类型：openai、anthropic 或 deepseek。",
                },
            },
        ],
        content: {
            en: {
                title: "Chat response interrupted",
                short: "The chat response could not be completed. Check the network connection and provider settings, then try again.",
            },
            zh: {
                title: "聊天响应中断",
                short: "聊天响应未能完成。请检查网络连接和提供商设置后重试。",
            },
        },
    },
    {
        id: 21001,
        slug: "catalog-not-found",
        tag: "catalog.not-found",
        severity: "error",
        httpStatus: 404,
        manualId: "reference/errors/21001",
        attributes: [
            {
                name: "path",
                type: "string",
                optional: false,
                description: {
                    en: "The repository-relative path of the catalog resource that was not found.",
                    zh: "未找到的目录资源的仓库相对路径。",
                },
            },
        ],
        content: {
            en: {
                title: "Data not found",
                short: "The requested game data was not found on the content server. The channel may not have published it yet.",
            },
            zh: {
                title: "未找到数据",
                short: "内容服务器上未找到请求的游戏数据。该频道可能尚未发布此内容。",
            },
        },
    },
    {
        id: 21002,
        slug: "catalog-http-error",
        tag: "catalog.http-error",
        severity: "error",
        manualId: "reference/errors/21002",
        attributes: [
            {
                name: "path",
                type: "string",
                optional: false,
                description: {
                    en: "The repository-relative path of the catalog resource that failed.",
                    zh: "请求失败的目录资源的仓库相对路径。",
                },
            },
            {
                name: "status_code",
                type: "uint32",
                optional: true,
                description: {
                    en: "The HTTP status code returned by the content server, when known.",
                    zh: "内容服务器返回的 HTTP 状态码（已知时）。",
                },
            },
        ],
        content: {
            en: {
                title: "Content server error",
                short: "The content server returned an error. Try again later.",
            },
            zh: { title: "内容服务器错误", short: "内容服务器返回了错误。请稍后重试。" },
        },
    },
    {
        id: 21003,
        slug: "catalog-schema-error",
        tag: "catalog.schema-error",
        severity: "error",
        manualId: "reference/errors/21003",
        attributes: [
            {
                name: "path",
                type: "string",
                optional: false,
                description: {
                    en: "The repository-relative path of the catalog resource that could not be decoded.",
                    zh: "无法解码的目录资源的仓库相对路径。",
                },
            },
        ],
        content: {
            en: {
                title: "Unreadable server data",
                short: "The content server returned data this app cannot read. Update the app or try again later.",
            },
            zh: {
                title: "服务器数据无法读取",
                short: "内容服务器返回了当前应用无法读取的数据。请更新应用或稍后重试。",
            },
        },
    },
    {
        id: 21004,
        slug: "resource-index-unsupported",
        tag: "resource-index.unsupported",
        severity: "error",
        manualId: "reference/errors/21004",
        attributes: [
            {
                name: "format_version",
                type: "uint32",
                optional: false,
                description: {
                    en: "The resource index format version carried by the rejected data.",
                    zh: "被拒绝数据携带的资源索引格式版本。",
                },
            },
            {
                name: "max_supported",
                type: "uint32",
                optional: false,
                description: {
                    en: "The maximum resource index format version this app supports.",
                    zh: "当前应用支持的最高资源索引格式版本。",
                },
            },
        ],
        content: {
            en: {
                title: "Game data format not supported",
                short: "This channel's game data uses format v{format_version}, newer than the supported v{max_supported}. Update the app to continue.",
            },
            zh: {
                title: "游戏数据格式不受支持",
                short: "该频道的游戏数据格式为 v{format_version}，高于当前应用支持的 v{max_supported}。请更新应用后继续。",
            },
        },
    },
    {
        id: 21005,
        slug: "resource-index-legacy",
        tag: "resource-index.legacy-format",
        severity: "error",
        manualId: "reference/errors/21005",
        attributes: [
            {
                name: "format_version",
                type: "uint32",
                optional: false,
                description: {
                    en: "The resource index format version carried by the rejected data.",
                    zh: "被拒绝数据携带的资源索引格式版本。",
                },
            },
            {
                name: "min_supported",
                type: "uint32",
                optional: false,
                description: {
                    en: "The minimum resource index format version the web app accepts.",
                    zh: "网页版应用接受的最低资源索引格式版本。",
                },
            },
        ],
        content: {
            en: {
                title: "Game data format too old",
                short: "This channel's game data uses format v{format_version}. The web app needs v{min_supported} or later. Use the desktop app or wait for the channel to update.",
            },
            zh: {
                title: "游戏数据格式过旧",
                short: "该频道的游戏数据格式为 v{format_version}，网页版需要 v{min_supported} 或更高版本。请使用桌面应用或等待频道更新。",
            },
        },
    },
    {
        id: 21006,
        slug: "provisioning-checkout-failed",
        tag: "provisioning.checkout-failed",
        severity: "error",
        manualId: "reference/errors/21006",
        attributes: [],
        content: {
            en: {
                title: "Setup could not finish",
                short: "The downloaded game data could not be set up. Go back and select the game data again.",
            },
            zh: {
                title: "无法完成安装",
                short: "下载的游戏数据无法完成安装。请返回并重新选择游戏数据。",
            },
        },
    },
    {
        id: 21007,
        slug: "generation-navigation-schema",
        tag: "generation.navigation.schema",
        severity: "error",
        manualId: "reference/errors/21007",
        attributes: [],
        content: {
            en: {
                title: "Unreadable channel data",
                short: "The channel returned an invalid server or resource index. Try another channel or wait for it to be republished.",
            },
            zh: {
                title: "频道数据无法读取",
                short: "频道返回了无效的服务器或资源索引。请选择其他频道，或等待该频道重新发布。",
            },
        },
    },
    {
        id: 21008,
        slug: "welcome-provisioning-checkout-failed",
        tag: "welcome.provisioning.checkout-failed",
        severity: "error",
        manualId: "reference/errors/21008",
        attributes: [],
        content: {
            en: {
                title: "Setup could not finish",
                short: "Setup could not create a local checkout. Go back and select the game data again.",
            },
            zh: {
                title: "无法完成安装",
                short: "安装向导无法创建本地检出。请返回并重新选择游戏数据。",
            },
        },
    },
    {
        id: 21009,
        slug: "provisioning-blobs-incomplete",
        tag: "provisioning.blobs-incomplete",
        severity: "warning",
        manualId: "reference/errors/21009",
        attributes: [
            {
                name: "count",
                type: "uint32",
                optional: false,
                description: {
                    en: "The number of resource blobs that could not be downloaded or stored.",
                    zh: "无法下载或保存的资源数量。",
                },
            },
        ],
        content: {
            en: {
                title: "Some resources are missing",
                short: "The checkout was created with {count} missing resources. Use verify and repair in data settings to download them.",
            },
            zh: {
                title: "部分资源缺失",
                short: "检出已创建，但有 {count} 个资源缺失。请在数据设置中使用校验与修复下载缺失资源。",
            },
        },
    },
    {
        id: 21010,
        slug: "welcome-provisioning-incomplete",
        tag: "welcome.provisioning.incomplete",
        severity: "warning",
        manualId: "reference/errors/21010",
        attributes: [
            {
                name: "blob_count",
                type: "uint32",
                optional: false,
                description: {
                    en: "The number of missing resource blobs after welcome provisioning.",
                    zh: "欢迎向导安装后缺失的资源数量。",
                },
            },
            {
                name: "server_count",
                type: "uint32",
                optional: false,
                description: {
                    en: "The number of selected servers whose checkouts could not be created.",
                    zh: "所选服务器中无法创建检出的数量。",
                },
            },
        ],
        content: {
            en: {
                title: "Setup partially completed",
                short: "Setup finished with {blob_count} missing resources and {server_count} unavailable servers. Use data settings to repair resources or add the remaining servers.",
            },
            zh: {
                title: "安装部分完成",
                short: "安装已完成，但有 {blob_count} 个资源缺失、{server_count} 个服务器未能安装。请在数据设置中修复资源或添加剩余服务器。",
            },
        },
    },
    {
        id: 21011,
        slug: "provisioning-index-invalid",
        tag: "provisioning.index-invalid",
        severity: "error",
        manualId: "reference/errors/21011",
        attributes: [],
        content: {
            en: {
                title: "Unreadable game data index",
                short: "The checkout's resource index could not be decoded. Select another server or wait for the channel to be republished.",
            },
            zh: {
                title: "游戏数据索引无法读取",
                short: "无法解码检出的资源索引。请选择其他服务器，或等待频道重新发布。",
            },
        },
    },
    {
        id: 21012,
        slug: "welcome-provisioning-index-invalid",
        tag: "welcome.provisioning.index-invalid",
        severity: "error",
        manualId: "reference/errors/21012",
        attributes: [],
        content: {
            en: {
                title: "Unreadable setup data",
                short: "The welcome wizard could not decode a resource index. Go back and select another server or channel.",
            },
            zh: {
                title: "安装数据无法读取",
                short: "欢迎向导无法解码资源索引。请返回并选择其他服务器或频道。",
            },
        },
    },
    {
        id: 22001,
        slug: "channel-catalog-invalid",
        tag: "app.storage.channel-catalog-invalid",
        severity: "error",
        manualId: "reference/errors/22001",
        attributes: [],
        content: {
            en: {
                title: "Channel data is invalid",
                short: "The channel data could not be read. Try again later.",
            },
            zh: { title: "频道数据无效", short: "无法读取频道数据。请稍后重试。" },
        },
    },
    {
        id: 22002,
        slug: "channel-catalog-missing",
        tag: "app.storage.channel-catalog-missing",
        severity: "error",
        manualId: "reference/errors/22002",
        attributes: [],
        content: {
            en: {
                title: "Channel data is unavailable",
                short: "The requested channel data is unavailable. Check the selected channel and try again.",
            },
            zh: { title: "频道数据不可用", short: "请求的频道数据不可用。请检查所选频道后重试。" },
        },
    },
    {
        id: 22003,
        slug: "channel-catalog-write-failed",
        tag: "app.storage.channel-catalog-write-failed",
        severity: "error",
        manualId: "reference/errors/22003",
        attributes: [],
        content: {
            en: {
                title: "Channel data could not be saved",
                short: "Channel data could not be saved on this device. Check available storage and retry.",
            },
            zh: {
                title: "无法保存频道数据",
                short: "无法在此设备上保存频道数据。请检查可用存储空间后重试。",
            },
        },
    },
    {
        id: 22010,
        slug: "checkout-not-found",
        tag: "app.storage.checkout-not-found",
        severity: "error",
        manualId: "reference/errors/22010",
        attributes: [],
        content: {
            en: {
                title: "Data checkout is unavailable",
                short: "This data checkout is no longer available. Refresh the checkout list and try again.",
            },
            zh: { title: "数据检出不可用", short: "此数据检出已不可用。请刷新检出列表后重试。" },
        },
    },
    {
        id: 22011,
        slug: "checkout-server-unavailable",
        tag: "app.storage.checkout-server-unavailable",
        severity: "error",
        manualId: "reference/errors/22011",
        attributes: [],
        content: {
            en: {
                title: "Server data is unavailable",
                short: "Server data is missing from the selected generation. Refresh channel data and retry.",
            },
            zh: {
                title: "服务器数据不可用",
                short: "所选版本中缺少服务器数据。请刷新频道数据后重试。",
            },
        },
    },
    {
        id: 22012,
        slug: "checkout-history-unavailable",
        tag: "app.storage.checkout-history-unavailable",
        severity: "error",
        manualId: "reference/errors/22012",
        attributes: [],
        content: {
            en: {
                title: "Update history is unavailable",
                short: "The channel update history is unavailable. Retry the check later.",
            },
            zh: { title: "更新历史不可用", short: "频道更新历史不可用。请稍后重试检查。" },
        },
    },
    {
        id: 22013,
        slug: "checkout-update-data-unavailable",
        tag: "app.storage.checkout-update-data-unavailable",
        severity: "error",
        manualId: "reference/errors/22013",
        attributes: [],
        content: {
            en: {
                title: "Update data is unavailable",
                short: "Required update data could not be loaded. Check your connection and retry.",
            },
            zh: {
                title: "更新数据不可用",
                short: "无法加载所需的更新数据。请检查网络连接后重试。",
            },
        },
    },
    {
        id: 22014,
        slug: "checkout-update-download-failed",
        tag: "app.storage.checkout-update-download-failed",
        severity: "error",
        manualId: "reference/errors/22014",
        attributes: [],
        content: {
            en: {
                title: "Data update failed",
                short: "Some required game data could not be downloaded. Check your connection and retry.",
            },
            zh: {
                title: "数据更新失败",
                short: "无法下载部分所需游戏数据。请检查网络连接后重试。",
            },
        },
    },
    {
        id: 22015,
        slug: "checkout-resource-index-invalid",
        tag: "app.storage.checkout-resource-index-invalid",
        severity: "error",
        manualId: "reference/errors/22015",
        attributes: [],
        content: {
            en: {
                title: "Resource data is unavailable",
                short: "The resource index is missing or invalid. Refresh channel data and retry.",
            },
            zh: { title: "资源数据不可用", short: "资源索引缺失或无效。请刷新频道数据后重试。" },
        },
    },
    {
        id: 22016,
        slug: "repository-registry-corrupt",
        tag: "app.storage.repository-registry-corrupt",
        severity: "error",
        manualId: "reference/errors/22016",
        attributes: [],
        content: {
            en: {
                title: "Data repository needs attention",
                short: "The local checkout registry could not be read. Restore the data or contact support.",
            },
            zh: {
                title: "数据仓库需要处理",
                short: "无法读取本地检出注册表。请恢复数据或联系支持人员。",
            },
        },
    },
    {
        id: 22017,
        slug: "repository-initialization-failed",
        tag: "app.storage.repository-initialization-failed",
        severity: "error",
        manualId: "reference/errors/22017",
        attributes: [],
        content: {
            en: {
                title: "Data repository could not start",
                short: "The local data repository could not be initialized. Check available storage and retry.",
            },
            zh: {
                title: "数据仓库无法启动",
                short: "无法初始化本地数据仓库。请检查可用存储空间后重试。",
            },
        },
    },
    {
        id: 22018,
        slug: "release-index-invalid",
        tag: "app.storage.release-index-invalid",
        severity: "error",
        manualId: "reference/errors/22018",
        attributes: [],
        content: {
            en: {
                title: "Release information is invalid",
                short: "The release information could not be read. Try checking for updates again later.",
            },
            zh: { title: "版本信息无效", short: "无法读取版本信息。请稍后重新检查更新。" },
        },
    },
    {
        id: 22019,
        slug: "repository-schema-write-failed",
        tag: "app.storage.repository-schema-write-failed",
        severity: "error",
        manualId: "reference/errors/22019",
        attributes: [],
        content: {
            en: {
                title: "Storage could not be activated",
                short: "The storage version marker could not be saved. Check available storage and retry.",
            },
            zh: {
                title: "无法启用存储",
                short: "无法保存存储版本标记。请检查可用存储空间后重试。",
            },
        },
    },
    {
        id: 22020,
        slug: "repository-clear-failed",
        tag: "app.storage.repository-clear-failed",
        severity: "error",
        manualId: "reference/errors/22020",
        attributes: [],
        content: {
            en: {
                title: "Storage could not be cleared",
                short: "Some downloaded data could not be cleared. Check storage permissions and retry.",
            },
            zh: { title: "无法清理存储", short: "无法清理部分已下载数据。请检查存储权限后重试。" },
        },
    },
    {
        id: 22021,
        slug: "repository-migration-failed",
        tag: "app.storage.repository-migration-failed",
        severity: "error",
        manualId: "reference/errors/22021",
        attributes: [],
        content: {
            en: {
                title: "Data migration is incomplete",
                short: "Some legacy data could not be migrated. Check available storage and retry migration.",
            },
            zh: {
                title: "数据迁移未完成",
                short: "部分旧数据无法迁移。请检查可用存储空间后重试迁移。",
            },
        },
    },
    {
        id: 23001,
        slug: "app-update-no-artifact",
        tag: "app.update.no-artifact",
        severity: "error",
        manualId: "reference/errors/23001",
        attributes: [],
        content: {
            en: {
                title: "No update download available",
                short: "No compatible app update download is available for this device.",
            },
            zh: { title: "没有可用的更新下载", short: "此设备没有兼容的应用更新下载。" },
        },
    },
    {
        id: 23002,
        slug: "app-update-no-android-apk",
        tag: "app.update.no-artifact",
        severity: "error",
        manualId: "reference/errors/23002",
        attributes: [],
        content: {
            en: {
                title: "No Android APK available",
                short: "This release does not include an Android APK. Download it manually or wait for a release with Android artifacts.",
            },
            zh: {
                title: "没有 Android APK",
                short: "此版本不包含 Android APK。请手动下载，或等待包含 Android 产物的版本。",
            },
        },
    },
    {
        id: 23003,
        slug: "app-update-download-failed",
        tag: "app.update.download-failed",
        severity: "error",
        manualId: "reference/errors/23003",
        attributes: [
            {
                name: "status_code",
                type: "uint32",
                optional: true,
                description: {
                    en: "The HTTP response status code of the failed download, when a response was received.",
                    zh: "下载失败时收到的 HTTP 响应状态码（如果收到了响应）。",
                },
            },
        ],
        content: {
            en: {
                title: "Update download failed",
                short: "The app update could not be downloaded. Check your connection and try again.",
            },
            zh: { title: "更新下载失败", short: "无法下载应用更新。请检查网络连接后重试。" },
        },
    },
    {
        id: 23004,
        slug: "app-update-download-incomplete",
        tag: "app.update.download-incomplete",
        severity: "error",
        manualId: "reference/errors/23004",
        attributes: [
            {
                name: "expected_bytes",
                type: "uint32",
                optional: false,
                description: {
                    en: "The expected size of the update artifact in bytes.",
                    zh: "更新产物的预期大小（字节）。",
                },
            },
            {
                name: "received_bytes",
                type: "uint32",
                optional: false,
                description: {
                    en: "The number of bytes actually received before the download ended.",
                    zh: "下载结束前实际收到的字节数。",
                },
            },
        ],
        content: {
            en: {
                title: "Incomplete update download",
                short: "The update download ended early ({received_bytes} of {expected_bytes} bytes). Try again.",
            },
            zh: {
                title: "更新下载不完整",
                short: "更新下载提前结束（{received_bytes}/{expected_bytes} 字节）。请重试。",
            },
        },
    },
    {
        id: 23005,
        slug: "app-update-download-storage",
        tag: "app.update.download-storage",
        severity: "error",
        manualId: "reference/errors/23005",
        attributes: [],
        content: {
            en: {
                title: "Could not save the update",
                short: "The update could not be written to device storage. Free up space and try again.",
            },
            zh: { title: "无法保存更新", short: "无法将更新写入设备存储。请释放存储空间后重试。" },
        },
    },
    {
        id: 23006,
        slug: "app-update-verification-failed",
        tag: "app.update.verification-failed",
        severity: "error",
        manualId: "reference/errors/23006",
        attributes: [
            {
                name: "expected_hash",
                type: "string",
                optional: true,
                description: {
                    en: "The SHA-256 content hash the update artifact was expected to match.",
                    zh: "更新产物预期匹配的 SHA-256 内容哈希。",
                },
            },
            {
                name: "actual_hash",
                type: "string",
                optional: true,
                description: {
                    en: "The SHA-256 content hash computed from the downloaded artifact.",
                    zh: "从下载的更新产物计算得到的 SHA-256 内容哈希。",
                },
            },
        ],
        content: {
            en: {
                title: "Update verification failed",
                short: "The downloaded update did not pass integrity verification. Download it again.",
            },
            zh: { title: "更新校验失败", short: "下载的更新未通过完整性校验。请重新下载。" },
        },
    },
    {
        id: 23007,
        slug: "app-update-artifact-missing",
        tag: "app.update.artifact-missing",
        severity: "error",
        manualId: "reference/errors/23007",
        attributes: [],
        content: {
            en: {
                title: "Update file missing",
                short: "The downloaded update file could not be found. Download the update again.",
            },
            zh: { title: "更新文件缺失", short: "找不到已下载的更新文件。请重新下载更新。" },
        },
    },
    {
        id: 23008,
        slug: "app-update-install-permission",
        tag: "app.update.install-permission",
        severity: "warning",
        manualId: "reference/errors/23008",
        attributes: [],
        content: {
            en: {
                title: "Install permission required",
                short: "Allow installing apps from this source to update the app, then try again.",
            },
            zh: {
                title: "需要安装权限",
                short: "请允许来自此来源的应用安装以更新应用，然后重试。",
            },
        },
    },
    {
        id: 23009,
        slug: "app-update-open-settings-failed",
        tag: "app.update.open-settings-failed",
        severity: "error",
        manualId: "reference/errors/23009",
        attributes: [],
        content: {
            en: {
                title: "Could not open settings",
                short: "The system settings page could not be opened. Open the app install permission settings manually and try again.",
            },
            zh: {
                title: "无法打开设置",
                short: "无法打开系统设置页面。请手动打开应用安装权限设置后重试。",
            },
        },
    },
    {
        id: 23010,
        slug: "app-update-install-failed",
        tag: "app.update.install-failed",
        severity: "error",
        manualId: "reference/errors/23010",
        attributes: [
            {
                name: "code",
                type: "string",
                optional: true,
                description: {
                    en: "The platform installer error code reported for the failed installation, when available.",
                    zh: "平台安装程序为失败安装报告的错误代码（如果可用）。",
                },
            },
        ],
        content: {
            en: {
                title: "Update install failed",
                short: "The system could not install the downloaded update. Try again or install the downloaded APK manually.",
            },
            zh: {
                title: "更新安装失败",
                short: "系统无法安装下载的更新。请重试，或手动安装已下载的 APK。",
            },
        },
    },
    {
        id: 23011,
        slug: "app-update-check-failed",
        tag: "app.update.check-failed",
        severity: "error",
        manualId: "reference/errors/23011",
        attributes: [],
        content: {
            en: {
                title: "Update check failed",
                short: "The app release information could not be refreshed. Try checking for updates again.",
            },
            zh: { title: "更新检查失败", short: "无法刷新应用版本信息。请重新检查更新。" },
        },
    },
    {
        id: 23012,
        slug: "app-update-version-invalid",
        tag: "app.update.version-invalid",
        severity: "error",
        manualId: "reference/errors/23012",
        attributes: [],
        content: {
            en: {
                title: "App versions could not be compared",
                short: "The installed or published app version is invalid. Refresh the release information or use a supported app build.",
            },
            zh: {
                title: "无法比较应用版本",
                short: "已安装或已发布的应用版本无效。请刷新版本信息，或使用受支持的应用构建。",
            },
        },
    },
    {
        id: 23013,
        slug: "app-update-open-link-failed",
        tag: "app.update.open-link-failed",
        severity: "error",
        manualId: "reference/errors/23013",
        attributes: [],
        content: {
            en: {
                title: "Could not open the update download",
                short: "The browser could not open the update link. Copy the link and open it manually.",
            },
            zh: {
                title: "无法打开更新下载",
                short: "浏览器无法打开更新链接。请复制链接后手动打开。",
            },
        },
    },
    {
        id: 23014,
        slug: "app-update-copy-link-failed",
        tag: "app.update.copy-link-failed",
        severity: "error",
        manualId: "reference/errors/23014",
        attributes: [],
        content: {
            en: {
                title: "Could not copy the update link",
                short: "The update link could not be copied to the clipboard. Try again or open the download in a browser.",
            },
            zh: {
                title: "无法复制更新链接",
                short: "无法将更新链接复制到剪贴板。请重试，或在浏览器中打开下载。",
            },
        },
    },
    {
        id: 23015,
        slug: "app-update-verification-read-failed",
        tag: "app.update.verification-read-failed",
        severity: "error",
        manualId: "reference/errors/23015",
        attributes: [],
        content: {
            en: {
                title: "Could not read the update for verification",
                short: "The downloaded update could not be read for verification. Check device storage and download the update again.",
            },
            zh: {
                title: "无法读取更新进行校验",
                short: "无法读取已下载的更新进行校验。请检查设备存储并重新下载更新。",
            },
        },
    },
    {
        id: 24001,
        slug: "storage-root-conflict",
        tag: "app.storage.root-conflict",
        severity: "error",
        manualId: "reference/errors/24001",
        attributes: [],
        content: {
            en: {
                title: "Storage destination contains app data",
                short: "The selected folder already contains app storage folders. Choose an empty destination and try again.",
            },
            zh: {
                title: "存储目标已包含应用数据",
                short: "所选文件夹已包含应用存储文件夹。请选择空的目标文件夹后重试。",
            },
        },
    },
    {
        id: 24002,
        slug: "storage-root-move-failed",
        tag: "app.storage.root-move-failed",
        severity: "error",
        manualId: "reference/errors/24002",
        attributes: [],
        content: {
            en: {
                title: "Storage move failed",
                short: "App data could not be moved to the selected folder. Check folder access and free space, then retry.",
            },
            zh: {
                title: "存储移动失败",
                short: "无法将应用数据移动到所选文件夹。请检查文件夹权限和可用空间后重试。",
            },
        },
    },
    {
        id: 24003,
        slug: "storage-root-preference-failed",
        tag: "app.storage.root-preference-failed",
        severity: "error",
        manualId: "reference/errors/24003",
        attributes: [],
        content: {
            en: {
                title: "Storage location could not be saved",
                short: "The storage location preference could not be saved. Check access to the default app support folder before restarting.",
            },
            zh: {
                title: "无法保存存储位置",
                short: "无法保存存储位置偏好设置。请在重启前检查默认应用支持文件夹的访问权限。",
            },
        },
    },
    {
        id: 24006,
        slug: "description-link-failed",
        tag: "app.description.link-failed",
        severity: "error",
        manualId: "reference/errors/24006",
        attributes: [],
        content: {
            en: {
                title: "Description link could not be opened",
                short: "The external link in this description could not be opened. Check that a browser is available and try again.",
            },
            zh: {
                title: "无法打开描述中的链接",
                short: "无法打开此描述中的外部链接。请检查是否有可用浏览器后重试。",
            },
        },
    },
    {
        id: 24007,
        slug: "description-item-failed",
        tag: "app.description.item-failed",
        severity: "error",
        manualId: "reference/errors/24007",
        attributes: [],
        content: {
            en: {
                title: "Referenced item could not be opened",
                short: "The item linked from this description could not be opened. Check the installed game data and try again.",
            },
            zh: {
                title: "无法打开引用的物品",
                short: "无法打开此描述中链接的物品。请检查已安装的游戏数据后重试。",
            },
        },
    },
    {
        id: 24008,
        slug: "storage-reset-failed",
        tag: "app.storage.reset-failed",
        severity: "error",
        manualId: "reference/errors/24008",
        attributes: [],
        content: {
            en: {
                title: "Storage reset failed",
                short: "App storage could not be fully reset or the app could not restart. Close other app instances and retry.",
            },
            zh: {
                title: "存储重置失败",
                short: "无法完全重置应用存储或重启应用。请关闭其他应用实例后重试。",
            },
        },
    },
    {
        id: 24021,
        slug: "character-load-failed",
        tag: "character.load-failed",
        severity: "error",
        manualId: "reference/errors/24021",
        attributes: [],
        content: {
            en: {
                title: "Character profile could not be loaded",
                short: "The character profile could not be read. Reopen the profile or restore it from a backup.",
            },
            zh: {
                title: "无法加载角色档案",
                short: "无法读取角色档案。请重新打开档案或从备份恢复。",
            },
        },
    },
    {
        id: 24022,
        slug: "character-save-failed",
        tag: "character.save-failed",
        severity: "error",
        manualId: "reference/errors/24022",
        attributes: [],
        content: {
            en: {
                title: "Character profile could not be saved",
                short: "Your character changes could not be saved. Check storage access and available space, then try saving again.",
            },
            zh: {
                title: "无法保存角色档案",
                short: "无法保存角色修改。请检查存储访问权限和可用空间，然后重试保存。",
            },
        },
    },
    {
        id: 24023,
        slug: "character-create-failed",
        tag: "character.create-failed",
        severity: "error",
        manualId: "reference/errors/24023",
        attributes: [],
        content: {
            en: {
                title: "Character profile could not be created",
                short: "The new character profile could not be stored. Check storage access and available space, then try again.",
            },
            zh: {
                title: "无法创建角色档案",
                short: "无法存储新角色档案。请检查存储访问权限和可用空间，然后重试。",
            },
        },
    },
    {
        id: 24024,
        slug: "character-clone-failed",
        tag: "character.clone-failed",
        severity: "error",
        manualId: "reference/errors/24024",
        attributes: [],
        content: {
            en: {
                title: "Character profile could not be copied",
                short: "The copied character profile could not be stored. Check storage access and available space, then try again.",
            },
            zh: {
                title: "无法复制角色档案",
                short: "无法存储角色档案副本。请检查存储访问权限和可用空间，然后重试。",
            },
        },
    },
    {
        id: 24025,
        slug: "character-delete-failed",
        tag: "character.delete-failed",
        severity: "error",
        manualId: "reference/errors/24025",
        attributes: [],
        content: {
            en: {
                title: "Character profile could not be deleted",
                short: "The character profile or its registry entry could not be removed. Check storage access and try again.",
            },
            zh: {
                title: "无法删除角色档案",
                short: "无法移除角色档案或其注册记录。请检查存储访问权限后重试。",
            },
        },
    },
    {
        id: 24026,
        slug: "report-response-invalid",
        tag: "report.response-invalid",
        severity: "error",
        manualId: "reference/errors/24026",
        attributes: [],
        content: {
            en: {
                title: "Report response could not be read",
                short: "The app could not read the report service response. Check whether your issue was created before submitting again.",
            },
            zh: {
                title: "无法读取反馈响应",
                short: "应用无法读取反馈服务响应。请先检查反馈是否已创建，再重新提交。",
            },
        },
    },
    {
        id: 24027,
        slug: "report-open-link-failed",
        tag: "report.open-link-failed",
        severity: "error",
        manualId: "reference/errors/24027",
        attributes: [],
        content: {
            en: {
                title: "Report link could not be opened",
                short: "The report link could not be opened. Check that a browser or mail application is available and try again.",
            },
            zh: {
                title: "无法打开反馈链接",
                short: "无法打开反馈链接。请检查是否有可用的浏览器或邮件应用，然后重试。",
            },
        },
    },
    {
        id: 24028,
        slug: "report-copy-contact-failed",
        tag: "report.copy-contact-failed",
        severity: "error",
        manualId: "reference/errors/24028",
        attributes: [],
        content: {
            en: {
                title: "Contact could not be copied",
                short: "The report contact could not be copied to the clipboard. Check clipboard access and try again.",
            },
            zh: {
                title: "无法复制联系方式",
                short: "无法将反馈联系方式复制到剪贴板。请检查剪贴板访问权限后重试。",
            },
        },
    },
    {
        id: 24029,
        slug: "manual-feedback-document-missing",
        tag: "manual.feedback-document-missing",
        severity: "error",
        manualId: "reference/errors/24029",
        attributes: [],
        content: {
            en: {
                title: "Manual page identity is missing",
                short: "This feedback has no manual page identifier. Reopen feedback from the manual page and try again.",
            },
            zh: {
                title: "缺少手册页面标识",
                short: "此反馈缺少手册页面标识。请从对应手册页面重新打开反馈后重试。",
            },
        },
    },
    {
        id: 24121,
        slug: "locale-db-download-unavailable",
        tag: "app.locale-db.download-unavailable",
        severity: "error",
        manualId: "reference/errors/24121",
        attributes: [],
        content: {
            en: {
                title: "Language database unavailable",
                short: "The selected language's database is not included in the current game data. Update the game data and try again.",
            },
            zh: {
                title: "语言数据库不可用",
                short: "当前游戏数据不包含所选语言的数据库。请更新游戏数据后重试。",
            },
        },
    },
    {
        id: 24122,
        slug: "locale-db-download-integrity",
        tag: "app.locale-db.download-integrity",
        severity: "error",
        manualId: "reference/errors/24122",
        attributes: [],
        content: {
            en: {
                title: "Language database verification failed",
                short: "The downloaded language database did not pass integrity verification. Retry the download; if it keeps failing, update the game data.",
            },
            zh: {
                title: "语言数据库校验失败",
                short: "下载的语言数据库未通过完整性校验。请重试下载；若仍失败，请更新游戏数据。",
            },
        },
    },
    {
        id: 24123,
        slug: "agent-db-download-unavailable",
        tag: "app.agent-db.download-unavailable",
        severity: "error",
        manualId: "reference/errors/24123",
        attributes: [],
        content: {
            en: {
                title: "Assistant database unavailable",
                short: "The AI assistant database is not included in the current game data. Update the game data and try again.",
            },
            zh: {
                title: "助手数据库不可用",
                short: "当前游戏数据不包含 AI 助手数据库。请更新游戏数据后重试。",
            },
        },
    },
    {
        id: 24124,
        slug: "agent-db-download-integrity",
        tag: "app.agent-db.download-integrity",
        severity: "error",
        manualId: "reference/errors/24124",
        attributes: [],
        content: {
            en: {
                title: "Assistant database verification failed",
                short: "The downloaded AI assistant database did not pass integrity verification. Retry the download; if it keeps failing, update the game data.",
            },
            zh: {
                title: "助手数据库校验失败",
                short: "下载的 AI 助手数据库未通过完整性校验。请重试下载；若仍失败，请更新游戏数据。",
            },
        },
    },
    {
        id: 24125,
        slug: "announcement-body-load-failed",
        tag: "app.announcement.body-load-failed",
        severity: "error",
        manualId: "reference/errors/24125",
        attributes: [],
        content: {
            en: {
                title: "Announcement unavailable",
                short: "The announcement text could not be loaded from the server. Try again later.",
            },
            zh: { title: "公告不可用", short: "无法从服务器加载公告内容。请稍后重试。" },
        },
    },
    {
        id: 24126,
        slug: "data-readiness-collection-decode-failed",
        tag: "app.data-readiness.collection-decode-failed",
        severity: "error",
        manualId: "reference/errors/24126",
        attributes: [],
        content: {
            en: {
                title: "Game data could not be loaded",
                short: "The installed game data could not be read. Retry loading it, or update the game data from data management.",
            },
            zh: {
                title: "无法加载游戏数据",
                short: "无法读取已安装的游戏数据。请重试加载，或在数据管理中更新游戏数据。",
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
    {
        id: 30003,
        slug: "platform-account-bad-request",
        tag: "platform.account.bad-request",
        severity: "error",
        httpStatus: 400,
        manualId: "reference/errors/30003",
        attributes: [],
        content: {
            en: {
                title: "Invalid request",
                short: "The request was malformed or failed validation. Check the request fields and try again.",
            },
            zh: { title: "请求无效", short: "请求格式错误或校验未通过。请检查请求字段后重试。" },
        },
    },
    {
        id: 30004,
        slug: "platform-account-email-taken",
        tag: "platform.account.email-taken",
        severity: "error",
        httpStatus: 409,
        manualId: "reference/errors/30004",
        attributes: [],
        content: {
            en: {
                title: "Email already registered",
                short: "An account with this email address already exists. Sign in instead, or reset the password if you lost access.",
            },
            zh: {
                title: "邮箱已被注册",
                short: "该邮箱地址已注册账户。请直接登录；如果无法访问账户，请重置密码。",
            },
        },
    },
    {
        id: 30005,
        slug: "platform-account-already-verified",
        tag: "platform.account.already-verified",
        severity: "error",
        httpStatus: 409,
        manualId: "reference/errors/30005",
        attributes: [],
        content: {
            en: {
                title: "Email already verified",
                short: "This email address is already verified. Sign in with your password instead.",
            },
            zh: { title: "邮箱已验证", short: "该邮箱地址已完成验证。请直接使用密码登录。" },
        },
    },
    {
        id: 30006,
        slug: "platform-account-email-unverified",
        tag: "platform.account.email-unverified",
        severity: "error",
        httpStatus: 403,
        manualId: "reference/errors/30006",
        attributes: [],
        content: {
            en: {
                title: "Email not verified",
                short: "Verify your email address before signing in. A fresh verification code is sent automatically when possible.",
            },
            zh: {
                title: "邮箱未验证",
                short: "请先验证邮箱地址再登录。条件允许时系统会自动发送新的验证码。",
            },
        },
    },
    {
        id: 30007,
        slug: "platform-account-otp-invalid",
        tag: "platform.account.otp-invalid",
        severity: "error",
        httpStatus: 401,
        manualId: "reference/errors/30007",
        attributes: [],
        content: {
            en: {
                title: "Incorrect code",
                short: "The verification code is incorrect. Check the latest email and try again; too many wrong attempts invalidate the code.",
            },
            zh: {
                title: "验证码错误",
                short: "验证码不正确。请核对最新邮件后重试；多次输入错误会使验证码失效。",
            },
        },
    },
    {
        id: 30008,
        slug: "platform-account-otp-expired",
        tag: "platform.account.otp-expired",
        severity: "error",
        httpStatus: 401,
        manualId: "reference/errors/30008",
        attributes: [],
        content: {
            en: {
                title: "Code expired",
                short: "The verification code has expired or was never issued. Request a new code and try again.",
            },
            zh: {
                title: "验证码已过期",
                short: "验证码已过期或从未签发。请重新获取验证码后重试。",
            },
        },
    },
    {
        id: 30009,
        slug: "platform-account-refresh-token-invalid",
        tag: "platform.account.invalid-token",
        severity: "error",
        httpStatus: 401,
        manualId: "reference/errors/30009",
        attributes: [],
        content: {
            en: {
                title: "Session expired",
                short: "The refresh token is invalid or expired. Sign in again to continue.",
            },
            zh: { title: "会话已过期", short: "刷新令牌无效或已过期。请重新登录以继续使用。" },
        },
    },
    {
        id: 30010,
        slug: "platform-account-access-token-invalid",
        tag: "platform.account.invalid-token",
        severity: "error",
        httpStatus: 401,
        manualId: "reference/errors/30010",
        attributes: [],
        content: {
            en: {
                title: "Sign-in required",
                short: "The access token is missing, invalid, or expired. Sign in again to continue.",
            },
            zh: { title: "需要登录", short: "访问令牌缺失、无效或已过期。请重新登录以继续使用。" },
        },
    },
    {
        id: 30011,
        slug: "platform-account-access-token-stale",
        tag: "platform.account.invalid-token",
        severity: "error",
        httpStatus: 401,
        manualId: "reference/errors/30011",
        attributes: [],
        content: {
            en: {
                title: "Session no longer valid",
                short: "This session was invalidated by an account change, such as a password reset. Sign in again to continue.",
            },
            zh: {
                title: "会话已失效",
                short: "此会话已因账户变更（如密码重置）而失效。请重新登录以继续使用。",
            },
        },
    },
    {
        id: 30012,
        slug: "platform-account-deregister-invalid-credentials",
        tag: "platform.account.invalid-credentials",
        severity: "error",
        httpStatus: 401,
        manualId: "reference/errors/30012",
        attributes: [],
        content: {
            en: {
                title: "Incorrect password",
                short: "The password is incorrect. Enter the account's current password to confirm deletion.",
            },
            zh: { title: "密码不正确", short: "密码不正确。请输入账户当前密码以确认注销。" },
        },
    },
    {
        id: 30013,
        slug: "platform-account-permission-denied",
        tag: "platform.account.permission-denied",
        severity: "error",
        httpStatus: 403,
        manualId: "reference/errors/30013",
        attributes: [
            {
                name: "action",
                type: "string",
                optional: false,
                description: {
                    en: "The ACL action the route requires, such as post:create.",
                    zh: "该路由所需的 ACL 操作，例如 post:create。",
                },
            },
        ],
        content: {
            en: {
                title: "Permission denied",
                short: "Your account does not have the permission required to perform this action.",
            },
            zh: { title: "权限不足", short: "您的账户没有执行此操作所需的权限。" },
        },
    },
    {
        id: 31001,
        slug: "platform-public-bad-request",
        tag: "platform.public.bad-request",
        severity: "error",
        httpStatus: 400,
        manualId: "reference/errors/31001",
        attributes: [],
        content: {
            en: {
                title: "Invalid request",
                short: "The request is malformed or failed validation. Check the parameters and try again.",
            },
            zh: { title: "请求无效", short: "请求格式错误或校验未通过。请检查参数后重试。" },
        },
    },
    {
        id: 31002,
        slug: "platform-public-not-found",
        tag: "platform.public.not-found",
        severity: "error",
        httpStatus: 404,
        manualId: "reference/errors/31002",
        attributes: [
            {
                name: "resource",
                type: "string",
                optional: false,
                description: {
                    en: "The kind of resource that was not found: post, fit, comment, or ship.",
                    zh: "未找到的资源类型：post、fit、comment 或 ship。",
                },
            },
        ],
        content: {
            en: {
                title: "Not found",
                short: "The requested content does not exist or was deleted.",
            },
            zh: { title: "未找到", short: "请求的内容不存在或已被删除。" },
        },
    },
    {
        id: 31003,
        slug: "platform-public-forbidden",
        tag: "platform.public.forbidden",
        severity: "error",
        httpStatus: 403,
        manualId: "reference/errors/31003",
        attributes: [
            {
                name: "action",
                type: "string",
                optional: false,
                description: {
                    en: "The ACL action whose resource qualifier check failed, such as post:delete.",
                    zh: "未通过资源限定符校验的 ACL 操作，例如 post:delete。",
                },
            },
        ],
        content: {
            en: {
                title: "Permission denied",
                short: "Your account does not have permission to modify this content.",
            },
            zh: { title: "权限不足", short: "您的账户没有权限修改此内容。" },
        },
    },
    {
        id: 31004,
        slug: "platform-public-fit-storage-request-failed",
        tag: "platform.public.fit-storage-request-failed",
        severity: "error",
        manualId: "reference/errors/31004",
        attributes: [],
        content: {
            en: {
                title: "Fit storage failed",
                short: "The fit storage service could not process the request. Try again later.",
            },
            zh: { title: "配装存储服务错误", short: "配装存储服务无法处理该请求。请稍后重试。" },
        },
    },
    {
        id: 32001,
        slug: "platform-fit-storage-malformed-request",
        tag: "platform.fit-storage.bad-request",
        severity: "error",
        httpStatus: 400,
        manualId: "reference/errors/32001",
        attributes: [],
        content: {
            en: {
                title: "Invalid upload request",
                short: "The fit upload could not be read. Check the request and try again.",
            },
            zh: { title: "上传请求无效", short: "无法读取配装上传请求。请检查请求后重试。" },
        },
    },
    {
        id: 32002,
        slug: "platform-fit-storage-invalid-fit-structure",
        tag: "platform.fit-storage.bad-request",
        severity: "error",
        httpStatus: 400,
        manualId: "reference/errors/32002",
        attributes: [],
        content: {
            en: {
                title: "Invalid fit structure",
                short: "The fit contains invalid slots, items, or values. Fix the fit and try again.",
            },
            zh: {
                title: "配装结构无效",
                short: "配装包含无效的槽位、物品或数值。请修正配装后重试。",
            },
        },
    },
    {
        id: 32003,
        slug: "platform-fit-storage-invalid-snapshot-hash",
        tag: "platform.fit-storage.bad-request",
        severity: "error",
        httpStatus: 400,
        manualId: "reference/errors/32003",
        attributes: [],
        content: {
            en: {
                title: "Invalid snapshot identifier",
                short: "The requested game data snapshot identifier is malformed. Update the app and try again.",
            },
            zh: {
                title: "数据快照标识无效",
                short: "请求的游戏数据快照标识格式不正确。请更新应用后重试。",
            },
        },
    },
    {
        id: 32004,
        slug: "platform-fit-storage-snapshot-incomplete",
        tag: "platform.fit-storage.snapshot-incomplete",
        severity: "error",
        httpStatus: 409,
        manualId: "reference/errors/32004",
        attributes: [
            {
                name: "server_id",
                type: "string",
                optional: false,
                description: {
                    en: "The game server the fit was uploaded for.",
                    zh: "配装上传所属的游戏服务器。",
                },
            },
            {
                name: "snapshot_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The requested game data snapshot hash that is not available.",
                    zh: "请求的游戏数据快照哈希（当前不可用）。",
                },
            },
            {
                name: "latest_snapshot_hash",
                type: "string",
                optional: true,
                description: {
                    en: "The server's newest completed snapshot, offered as a fallback candidate.",
                    zh: "该服务器最新的已完成快照，作为回退候选。",
                },
            },
        ],
        content: {
            en: {
                title: "Data snapshot not available",
                short: "The requested game data snapshot is not available on the platform. Try again later or choose a different snapshot.",
            },
            zh: {
                title: "数据快照不可用",
                short: "平台暂未提供请求的游戏数据快照。请稍后重试或选择其他快照。",
            },
        },
    },
    {
        id: 32005,
        slug: "platform-fit-storage-unknown-type",
        tag: "platform.fit-storage.unknown-type",
        severity: "error",
        httpStatus: 422,
        manualId: "reference/errors/32005",
        attributes: [
            {
                name: "type_id",
                type: "int32",
                optional: false,
                description: {
                    en: "The numeric type ID that has no row in the requested snapshot.",
                    zh: "在请求的快照中没有对应记录的数值类型 ID。",
                },
            },
        ],
        content: {
            en: {
                title: "Unknown item type",
                short: "The fit references an item type (ID {type_id}) that the platform's game data does not contain. Wait for the platform data to update and try again.",
            },
            zh: {
                title: "未知物品类型",
                short: "配装引用的物品类型（ID {type_id}）在平台游戏数据中不存在。请等待平台数据更新后重试。",
            },
        },
    },
    {
        id: 32006,
        slug: "platform-fit-storage-validation-failed",
        tag: "platform.fit-storage.validation-failed",
        severity: "error",
        httpStatus: 422,
        manualId: "reference/errors/32006",
        attributes: [
            {
                name: "issue_count",
                type: "uint32",
                optional: false,
                description: {
                    en: "The number of error-level validation issues the engine reported.",
                    zh: "引擎报告的错误级验证问题数量。",
                },
            },
        ],
        content: {
            en: {
                title: "Fit failed validation",
                short: "The fit failed platform validation with {issue_count} errors. Fix the fit and try again.",
            },
            zh: {
                title: "配装未通过验证",
                short: "配装未通过平台验证，共 {issue_count} 个错误。请修正配装后重试。",
            },
        },
    },
    {
        id: 32007,
        slug: "platform-fit-storage-fit-not-found",
        tag: "platform.fit-storage.not-found",
        severity: "error",
        httpStatus: 404,
        manualId: "reference/errors/32007",
        attributes: [
            {
                name: "fit_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The fit hash that has no stored snapshot.",
                    zh: "没有已存储快照的配装哈希。",
                },
            },
        ],
        content: {
            en: {
                title: "Fit not found",
                short: "The requested fit is not stored on the platform. Check the link or upload the fit first.",
            },
            zh: { title: "配装不存在", short: "平台未存储请求的配装。请检查链接或先上传该配装。" },
        },
    },
    {
        id: 32008,
        slug: "platform-fit-storage-route-not-found",
        tag: "platform.fit-storage.not-found",
        severity: "error",
        httpStatus: 404,
        manualId: "reference/errors/32008",
        attributes: [],
        content: {
            en: {
                title: "Endpoint not found",
                short: "The requested platform endpoint does not exist. Update the app and try again.",
            },
            zh: { title: "接口不存在", short: "请求的平台接口不存在。请更新应用后重试。" },
        },
    },
    {
        id: 33001,
        slug: "issue-redirect-invalid-json",
        tag: "issue.redirect.invalid-json",
        severity: "error",
        httpStatus: 400,
        manualId: "reference/errors/33001",
        attributes: [],
        content: {
            en: {
                title: "Unreadable report submission",
                short: "The report submission could not be read. Refresh the page and try again.",
            },
            zh: { title: "无法读取反馈提交", short: "无法读取反馈提交内容。请刷新页面后重试。" },
        },
    },
    {
        id: 33002,
        slug: "issue-redirect-validation-failed",
        tag: "issue.redirect.validation-failed",
        severity: "error",
        httpStatus: 400,
        manualId: "reference/errors/33002",
        attributes: [],
        content: {
            en: {
                title: "Invalid report submission",
                short: "Some report fields are missing or invalid. Review the form and try again.",
            },
            zh: { title: "反馈提交无效", short: "部分反馈字段缺失或无效。请检查表单后重试。" },
        },
    },
    {
        id: 33003,
        slug: "issue-redirect-misconfigured",
        tag: "issue.redirect.misconfigured",
        severity: "error",
        httpStatus: 500,
        manualId: "reference/errors/33003",
        attributes: [],
        content: {
            en: {
                title: "Report service unavailable",
                short: "The report service is not configured correctly. Try again later or contact the site operator.",
            },
            zh: {
                title: "反馈服务不可用",
                short: "反馈服务配置不正确。请稍后重试或联系站点运维人员。",
            },
        },
    },
    {
        id: 34001,
        slug: "data-sync-auth-unauthorized",
        tag: "data-sync.auth.unauthorized",
        severity: "error",
        httpStatus: 401,
        manualId: "reference/errors/34001",
        attributes: [],
        content: {
            en: {
                title: "Data sync authorization failed",
                short: "The data sync request did not carry a valid sync token. Check the configured token and try again.",
            },
            zh: {
                title: "数据同步授权失败",
                short: "数据同步请求未携带有效的同步令牌。请检查配置的令牌后重试。",
            },
        },
    },
    {
        id: 34002,
        slug: "data-sync-upgrade-required",
        tag: "data-sync.upgrade-required",
        severity: "error",
        httpStatus: 426,
        manualId: "reference/errors/34002",
        attributes: [],
        content: {
            en: {
                title: "WebSocket upgrade required",
                short: "The sync endpoint only accepts WebSocket upgrade requests. Connect with a WebSocket client and try again.",
            },
            zh: {
                title: "需要 WebSocket 升级",
                short: "同步端点仅接受 WebSocket 升级请求。请使用 WebSocket 客户端连接后重试。",
            },
        },
    },
    {
        id: 34003,
        slug: "data-sync-snapshot-invalid-selector",
        tag: "data-sync.snapshot.invalid-selector",
        severity: "error",
        httpStatus: 400,
        manualId: "reference/errors/34003",
        attributes: [],
        content: {
            en: {
                title: "Invalid snapshot selector",
                short: "The snapshot probe requires a server_id and a 64-character hexadecimal snapshot_hash. Correct the query parameters and try again.",
            },
            zh: {
                title: "快照选择器无效",
                short: "快照探测需要提供 server_id 和 64 位十六进制 snapshot_hash。请修正查询参数后重试。",
            },
        },
    },
    {
        id: 34004,
        slug: "data-sync-frame-invalid-json",
        tag: "data-sync.frame.invalid-json",
        severity: "error",
        manualId: "reference/errors/34004",
        attributes: [],
        content: {
            en: {
                title: "Malformed sync frame",
                short: "The sync frame was not valid JSON. Fix the client payload and resend the frame.",
            },
            zh: {
                title: "同步帧格式错误",
                short: "同步帧不是有效的 JSON。请修正客户端负载后重新发送该帧。",
            },
        },
    },
    {
        id: 34005,
        slug: "data-sync-frame-validation-failed",
        tag: "data-sync.frame.validation-failed",
        severity: "error",
        manualId: "reference/errors/34005",
        attributes: [],
        content: {
            en: {
                title: "Sync frame validation failed",
                short: "The sync frame failed schema validation. See the details field for the rejected fields, fix the payload, and resend the frame.",
            },
            zh: {
                title: "同步帧校验失败",
                short: "同步帧未通过架构校验。请查看 details 字段了解被拒绝的字段，修正负载后重新发送。",
            },
        },
    },
    {
        id: 34006,
        slug: "data-sync-content-invalid-base64",
        tag: "data-sync.content.invalid-base64",
        severity: "error",
        manualId: "reference/errors/34006",
        attributes: [
            {
                name: "family",
                type: "string",
                optional: false,
                description: {
                    en: "The engine data family of the rejected segment.",
                    zh: "被拒绝分段的引擎数据族。",
                },
            },
            {
                name: "content_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The declared SHA-256 content hash of the rejected segment, lowercase hex.",
                    zh: "被拒绝分段声明的 SHA-256 内容哈希（小写十六进制）。",
                },
            },
        ],
        content: {
            en: {
                title: "Invalid segment encoding",
                short: "The uploaded {family} segment is not valid base64. Re-encode the segment and resend it.",
            },
            zh: {
                title: "分段编码无效",
                short: "上传的 {family} 分段不是有效的 base64。请重新编码该分段并重新上传。",
            },
        },
    },
    {
        id: 34007,
        slug: "data-sync-content-hash-mismatch",
        tag: "data-sync.content.hash-mismatch",
        severity: "error",
        manualId: "reference/errors/34007",
        attributes: [
            {
                name: "family",
                type: "string",
                optional: false,
                description: {
                    en: "The engine data family of the rejected segment.",
                    zh: "被拒绝分段的引擎数据族。",
                },
            },
            {
                name: "content_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The declared SHA-256 content hash of the rejected segment, lowercase hex.",
                    zh: "被拒绝分段声明的 SHA-256 内容哈希（小写十六进制）。",
                },
            },
        ],
        content: {
            en: {
                title: "Segment hash mismatch",
                short: "The uploaded {family} segment does not hash to its declared content hash. Resend the segment from the source snapshot.",
            },
            zh: {
                title: "分段哈希不匹配",
                short: "上传的 {family} 分段与其声明的内容哈希不一致。请从源快照重新发送该分段。",
            },
        },
    },
    {
        id: 34008,
        slug: "data-sync-content-malformed-index",
        tag: "data-sync.content.malformed-index",
        severity: "error",
        manualId: "reference/errors/34008",
        attributes: [
            {
                name: "family",
                type: "string",
                optional: false,
                description: {
                    en: "The engine data family of the rejected segment.",
                    zh: "被拒绝分段的引擎数据族。",
                },
            },
            {
                name: "content_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The declared SHA-256 content hash of the rejected segment, lowercase hex.",
                    zh: "被拒绝分段声明的 SHA-256 内容哈希（小写十六进制）。",
                },
            },
        ],
        content: {
            en: {
                title: "Malformed segment index",
                short: "The uploaded {family} segment has a malformed entry index. Rebuild the segment and resend it.",
            },
            zh: {
                title: "分段索引格式错误",
                short: "上传的 {family} 分段具有格式错误的条目索引。请重建该分段并重新上传。",
            },
        },
    },
    {
        id: 34009,
        slug: "data-sync-content-metadata-mismatch",
        tag: "data-sync.content.metadata-mismatch",
        severity: "error",
        manualId: "reference/errors/34009",
        attributes: [
            {
                name: "family",
                type: "string",
                optional: false,
                description: {
                    en: "The engine data family of the rejected segment.",
                    zh: "被拒绝分段的引擎数据族。",
                },
            },
            {
                name: "content_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The declared SHA-256 content hash of the rejected segment, lowercase hex.",
                    zh: "被拒绝分段声明的 SHA-256 内容哈希（小写十六进制）。",
                },
            },
        ],
        content: {
            en: {
                title: "Segment metadata mismatch",
                short: "The declared entry count or id range of the uploaded {family} segment disagrees with its content. Rebuild the segment and resend it.",
            },
            zh: {
                title: "分段元数据不匹配",
                short: "上传的 {family} 分段声明的条目数量或 ID 范围与其内容不一致。请重建该分段并重新上传。",
            },
        },
    },
    {
        id: 34010,
        slug: "data-sync-snapshot-already-complete",
        tag: "data-sync.snapshot.already-complete",
        severity: "error",
        manualId: "reference/errors/34010",
        attributes: [
            {
                name: "server_id",
                type: "string",
                optional: false,
                description: {
                    en: "The server whose snapshot is already frozen.",
                    zh: "其快照已被冻结的服务器。",
                },
            },
            {
                name: "snapshot_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The snapshot hash of the frozen snapshot, lowercase hex.",
                    zh: "已冻结快照的哈希（小写十六进制）。",
                },
            },
        ],
        content: {
            en: {
                title: "Snapshot already complete",
                short: "The snapshot for {server_id} is already frozen and cannot be modified. Sync a new snapshot instead.",
            },
            zh: {
                title: "快照已完成",
                short: "服务器 {server_id} 的快照已冻结，无法修改。请改为同步新的快照。",
            },
        },
    },
    {
        id: 34011,
        slug: "data-sync-register-duplicate-links",
        tag: "data-sync.register.duplicate-links",
        severity: "error",
        manualId: "reference/errors/34011",
        attributes: [
            {
                name: "server_id",
                type: "string",
                optional: false,
                description: {
                    en: "The server whose snapshot the register frame targets.",
                    zh: "注册帧目标快照所属的服务器。",
                },
            },
            {
                name: "snapshot_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The snapshot hash the register frame targets, lowercase hex.",
                    zh: "注册帧目标快照的哈希（小写十六进制）。",
                },
            },
        ],
        content: {
            en: {
                title: "Duplicate segment links",
                short: "A register frame for {server_id} linked the same segment more than once in one family. Deduplicate the frame's links and resend it.",
            },
            zh: {
                title: "分段链接重复",
                short: "发往 {server_id} 的注册帧在同一数据族中重复链接了同一分段。请去除重复链接后重新发送。",
            },
        },
    },
    {
        id: 34012,
        slug: "data-sync-register-unknown-blobs",
        tag: "data-sync.register.unknown-blobs",
        severity: "error",
        manualId: "reference/errors/34012",
        attributes: [
            {
                name: "server_id",
                type: "string",
                optional: false,
                description: {
                    en: "The server whose snapshot the register frame targets.",
                    zh: "注册帧目标快照所属的服务器。",
                },
            },
            {
                name: "snapshot_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The snapshot hash the register frame targets, lowercase hex.",
                    zh: "注册帧目标快照的哈希（小写十六进制）。",
                },
            },
        ],
        content: {
            en: {
                title: "Unknown segment references",
                short: "A register frame for {server_id} referenced segments the server does not hold. Upload the missing segments, then register again.",
            },
            zh: {
                title: "未知的分段引用",
                short: "发往 {server_id} 的注册帧引用了服务器不持有的分段。请先上传缺失的分段，然后重新注册。",
            },
        },
    },
    {
        id: 34013,
        slug: "data-sync-snapshot-incomplete",
        tag: "data-sync.snapshot.incomplete",
        severity: "error",
        manualId: "reference/errors/34013",
        attributes: [
            {
                name: "server_id",
                type: "string",
                optional: false,
                description: {
                    en: "The server whose snapshot failed the completeness check.",
                    zh: "其快照未通过完整性检查的服务器。",
                },
            },
            {
                name: "snapshot_hash",
                type: "string",
                optional: false,
                description: {
                    en: "The snapshot hash that failed the completeness check, lowercase hex.",
                    zh: "未通过完整性检查的快照哈希（小写十六进制）。",
                },
            },
            {
                name: "expected",
                type: "uint32",
                optional: false,
                description: {
                    en: "The entry count the uploader declared for the snapshot.",
                    zh: "上传方为该快照声明的条目数量。",
                },
            },
            {
                name: "registered",
                type: "uint32",
                optional: false,
                description: {
                    en: "The entry count summed over the snapshot's registered segment links.",
                    zh: "该快照已注册分段链接求和得到的条目数量。",
                },
            },
        ],
        content: {
            en: {
                title: "Snapshot incomplete",
                short: "The snapshot for {server_id} has {registered} linked entries, but the uploader declared {expected}. Upload and link every segment, then complete again.",
            },
            zh: {
                title: "快照不完整",
                short: "服务器 {server_id} 的快照已链接 {registered} 个条目，但上传方声明为 {expected}。请上传并链接全部分段后重新完成。",
            },
        },
    },
    {
        id: 35001,
        slug: "release-misconfigured",
        tag: "release.misconfigured",
        severity: "error",
        httpStatus: 500,
        manualId: "reference/errors/35001",
        attributes: [],
        content: {
            en: {
                title: "Download service unavailable",
                short: "The download service is not configured correctly. Try again later or contact the site operator.",
            },
            zh: {
                title: "下载服务不可用",
                short: "下载服务配置不正确。请稍后重试或联系站点运维人员。",
            },
        },
    },
    {
        id: 35002,
        slug: "release-registry-not-found",
        tag: "release.registry.not-found",
        severity: "error",
        httpStatus: 404,
        manualId: "reference/errors/35002",
        attributes: [],
        content: {
            en: {
                title: "No releases published",
                short: "No release registry was found. The first release has not been published yet; check back later.",
            },
            zh: {
                title: "暂无已发布版本",
                short: "未找到版本注册信息。首个版本尚未发布，请稍后再查看。",
            },
        },
    },
    {
        id: 35003,
        slug: "release-channel-unavailable",
        tag: "release.channel.unavailable",
        severity: "error",
        manualId: "reference/errors/35003",
        attributes: [],
        content: {
            en: {
                title: "Release channel unavailable",
                short: "One release channel could not be loaded. Other channels may still be available; try again later.",
            },
            zh: {
                title: "发布频道不可用",
                short: "某个发布频道暂时无法加载。其他频道可能仍然可用，请稍后重试。",
            },
        },
    },
    {
        id: 35004,
        slug: "release-channel-not-found",
        tag: "release.channel.not-found",
        severity: "error",
        httpStatus: 404,
        manualId: "reference/errors/35004",
        attributes: [
            {
                name: "channel",
                type: "string",
                optional: false,
                description: {
                    en: "The release channel from the request path.",
                    zh: "请求路径中的发布频道。",
                },
            },
        ],
        content: {
            en: {
                title: "Unknown release channel",
                short: "The release channel {channel} does not exist. Choose a different channel and try again.",
            },
            zh: {
                title: "未知的发布频道",
                short: "发布频道 {channel} 不存在。请选择其他频道后重试。",
            },
        },
    },
    {
        id: 35005,
        slug: "release-variant-not-found",
        tag: "release.variant.not-found",
        severity: "error",
        httpStatus: 404,
        manualId: "reference/errors/35005",
        attributes: [
            {
                name: "channel",
                type: "string",
                optional: false,
                description: {
                    en: "The release channel from the request path.",
                    zh: "请求路径中的发布频道。",
                },
            },
            {
                name: "variant",
                type: "string",
                optional: false,
                description: {
                    en: "The download variant from the request path.",
                    zh: "请求路径中的下载变体。",
                },
            },
        ],
        content: {
            en: {
                title: "Unknown download variant",
                short: "The download variant {variant} is not available on channel {channel}. Choose a different build and try again.",
            },
            zh: {
                title: "未知的下载变体",
                short: "频道 {channel} 上没有下载变体 {variant}。请选择其他构建后重试。",
            },
        },
    },
    {
        id: 35006,
        slug: "release-stale-content-hash",
        tag: "release.content-hash.stale",
        severity: "error",
        httpStatus: 404,
        manualId: "reference/errors/35006",
        attributes: [
            {
                name: "channel",
                type: "string",
                optional: false,
                description: {
                    en: "The release channel from the request path.",
                    zh: "请求路径中的发布频道。",
                },
            },
            {
                name: "variant",
                type: "string",
                optional: false,
                description: {
                    en: "The download variant from the request path.",
                    zh: "请求路径中的下载变体。",
                },
            },
        ],
        content: {
            en: {
                title: "Download link expired",
                short: "The download link for {variant} on channel {channel} is outdated. Reload the download page and try again.",
            },
            zh: {
                title: "下载链接已过期",
                short: "频道 {channel} 上 {variant} 的下载链接已过期。请刷新下载页面后重试。",
            },
        },
    },
    {
        id: 35007,
        slug: "release-blob-not-found",
        tag: "release.blob.not-found",
        severity: "error",
        httpStatus: 404,
        manualId: "reference/errors/35007",
        attributes: [],
        content: {
            en: {
                title: "Download file missing",
                short: "The requested download file is missing from storage. Try again later or contact the site operator.",
            },
            zh: {
                title: "下载文件缺失",
                short: "请求的下载文件在存储中缺失。请稍后重试或联系站点运维人员。",
            },
        },
    },
    {
        id: 36001,
        slug: "email-filter-subject-prefix",
        tag: "email.filter.subject-prefix",
        severity: "error",
        manualId: "reference/errors/36001",
        attributes: [
            {
                name: "required_prefix",
                type: "string",
                optional: false,
                description: {
                    en: "The subject prefix the email filter requires for forwarding.",
                    zh: "邮件过滤器要求转发所需的主题前缀。",
                },
            },
        ],
        content: {
            en: {
                title: "Email subject not accepted",
                short: "The email subject must start with {required_prefix}. Update the subject and resend the message.",
            },
            zh: {
                title: "邮件主题不被接受",
                short: "邮件主题必须以 {required_prefix} 开头。请修改主题后重新发送邮件。",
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
    fitImportEmptyInput: 12003,
    fitImportFittingLinkUnsupported: 12004,
    fitImportEfaVersionUnsupported: 12005,
    fitImportEfaPayloadInvalid: 12006,
    fitImportEftInvalid: 12007,
    fitImportShipUnavailable: 12008,
    fitImportDataUnavailable: 12009,
    fitImportKillmailEmptyInput: 12010,
    fitImportKillmailInvalidUrl: 12011,
    fitImportKillmailNotFound: 12012,
    fitImportKillmailFetchBlocked: 12013,
    fitImportKillmailFetchFailed: 12014,
    fitImportKillmailInvalidJson: 12015,
    fitImportKillmailUpstreamInvalid: 12016,
    fitImportKillmailShipUnavailable: 12017,
    fitImportKillmailDataUnavailable: 12018,
    fitLinkInvalid: 12019,
    fitLinkNotFound: 12020,
    fitLinkPayloadInvalid: 12021,
    fitLinkVersionUnsupported: 12022,
    fitUploadDataNotReady: 12101,
    fitShareLoadFailed: 12102,
    nativeEngineInitializationFailed: 20001,
    chatModelListingFailed: 20002,
    chatModelListingConfigInvalid: 20003,
    chatSessionConfigInvalid: 20004,
    chatCompletionFailed: 20005,
    chatStreamFailed: 20006,
    catalogNotFound: 21001,
    catalogHttpError: 21002,
    catalogSchemaError: 21003,
    resourceIndexUnsupported: 21004,
    resourceIndexLegacy: 21005,
    provisioningCheckoutFailed: 21006,
    generationNavigationSchema: 21007,
    welcomeProvisioningCheckoutFailed: 21008,
    provisioningBlobsIncomplete: 21009,
    welcomeProvisioningIncomplete: 21010,
    provisioningIndexInvalid: 21011,
    welcomeProvisioningIndexInvalid: 21012,
    channelCatalogInvalid: 22001,
    channelCatalogMissing: 22002,
    channelCatalogWriteFailed: 22003,
    checkoutNotFound: 22010,
    checkoutServerUnavailable: 22011,
    checkoutHistoryUnavailable: 22012,
    checkoutUpdateDataUnavailable: 22013,
    checkoutUpdateDownloadFailed: 22014,
    checkoutResourceIndexInvalid: 22015,
    repositoryRegistryCorrupt: 22016,
    repositoryInitializationFailed: 22017,
    releaseIndexInvalid: 22018,
    repositorySchemaWriteFailed: 22019,
    repositoryClearFailed: 22020,
    repositoryMigrationFailed: 22021,
    appUpdateNoArtifact: 23001,
    appUpdateNoAndroidApk: 23002,
    appUpdateDownloadFailed: 23003,
    appUpdateDownloadIncomplete: 23004,
    appUpdateDownloadStorage: 23005,
    appUpdateVerificationFailed: 23006,
    appUpdateArtifactMissing: 23007,
    appUpdateInstallPermission: 23008,
    appUpdateOpenSettingsFailed: 23009,
    appUpdateInstallFailed: 23010,
    appUpdateCheckFailed: 23011,
    appUpdateVersionInvalid: 23012,
    appUpdateOpenLinkFailed: 23013,
    appUpdateCopyLinkFailed: 23014,
    appUpdateVerificationReadFailed: 23015,
    storageRootConflict: 24001,
    storageRootMoveFailed: 24002,
    storageRootPreferenceFailed: 24003,
    descriptionLinkFailed: 24006,
    descriptionItemFailed: 24007,
    storageResetFailed: 24008,
    characterLoadFailed: 24021,
    characterSaveFailed: 24022,
    characterCreateFailed: 24023,
    characterCloneFailed: 24024,
    characterDeleteFailed: 24025,
    reportResponseInvalid: 24026,
    reportOpenLinkFailed: 24027,
    reportCopyContactFailed: 24028,
    manualFeedbackDocumentMissing: 24029,
    localeDbDownloadUnavailable: 24121,
    localeDbDownloadIntegrity: 24122,
    agentDbDownloadUnavailable: 24123,
    agentDbDownloadIntegrity: 24124,
    announcementBodyLoadFailed: 24125,
    dataReadinessCollectionDecodeFailed: 24126,
    platformAccountInvalidCredentials: 30001,
    platformAccountRateLimited: 30002,
    platformAccountBadRequest: 30003,
    platformAccountEmailTaken: 30004,
    platformAccountAlreadyVerified: 30005,
    platformAccountEmailUnverified: 30006,
    platformAccountOtpInvalid: 30007,
    platformAccountOtpExpired: 30008,
    platformAccountRefreshTokenInvalid: 30009,
    platformAccountAccessTokenInvalid: 30010,
    platformAccountAccessTokenStale: 30011,
    platformAccountDeregisterInvalidCredentials: 30012,
    platformAccountPermissionDenied: 30013,
    platformPublicBadRequest: 31001,
    platformPublicNotFound: 31002,
    platformPublicForbidden: 31003,
    platformPublicFitStorageRequestFailed: 31004,
    platformFitStorageMalformedRequest: 32001,
    platformFitStorageInvalidFitStructure: 32002,
    platformFitStorageInvalidSnapshotHash: 32003,
    platformFitStorageSnapshotIncomplete: 32004,
    platformFitStorageUnknownType: 32005,
    platformFitStorageValidationFailed: 32006,
    platformFitStorageFitNotFound: 32007,
    platformFitStorageRouteNotFound: 32008,
    issueRedirectInvalidJson: 33001,
    issueRedirectValidationFailed: 33002,
    issueRedirectMisconfigured: 33003,
    dataSyncAuthUnauthorized: 34001,
    dataSyncUpgradeRequired: 34002,
    dataSyncSnapshotInvalidSelector: 34003,
    dataSyncFrameInvalidJson: 34004,
    dataSyncFrameValidationFailed: 34005,
    dataSyncContentInvalidBase64: 34006,
    dataSyncContentHashMismatch: 34007,
    dataSyncContentMalformedIndex: 34008,
    dataSyncContentMetadataMismatch: 34009,
    dataSyncSnapshotAlreadyComplete: 34010,
    dataSyncRegisterDuplicateLinks: 34011,
    dataSyncRegisterUnknownBlobs: 34012,
    dataSyncSnapshotIncomplete: 34013,
    releaseMisconfigured: 35001,
    releaseRegistryNotFound: 35002,
    releaseChannelUnavailable: 35003,
    releaseChannelNotFound: 35004,
    releaseVariantNotFound: 35005,
    releaseStaleContentHash: 35006,
    releaseBlobNotFound: 35007,
    emailFilterSubjectPrefix: 36001,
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
    fitImportEmptyInput: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportEmptyInput, "fit.import.empty-input", {}),
    fitImportFittingLinkUnsupported: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.fitImportFittingLinkUnsupported,
            "fit.import.fitting-link-unsupported",
            {},
        ),
    fitImportEfaVersionUnsupported: ({ version }: { version?: number } = {}): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.fitImportEfaVersionUnsupported,
            "fit.import.efa-version-unsupported",
            {
                ...(version === undefined ? {} : { version: version }),
            },
        ),
    fitImportEfaPayloadInvalid: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportEfaPayloadInvalid, "fit.import.efa-payload-invalid", {}),
    fitImportEftInvalid: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportEftInvalid, "fit.import.eft-invalid", {}),
    fitImportShipUnavailable: ({ shipName }: { shipName: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportShipUnavailable, "fit.import.ship-unavailable", {
            ship_name: shipName,
        }),
    fitImportDataUnavailable: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportDataUnavailable, "fit.import.data-unavailable", {}),
    fitImportKillmailEmptyInput: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportKillmailEmptyInput, "fit.import.killmail.empty-input", {}),
    fitImportKillmailInvalidUrl: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportKillmailInvalidUrl, "fit.import.killmail.invalid-url", {}),
    fitImportKillmailNotFound: ({ killmailId }: { killmailId: number }): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitImportKillmailNotFound, "fit.import.killmail.not-found", {
            killmail_id: killmailId,
        }),
    fitImportKillmailFetchBlocked: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.fitImportKillmailFetchBlocked,
            "fit.import.killmail.fetch-blocked",
            {},
        ),
    fitImportKillmailFetchFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.fitImportKillmailFetchFailed,
            "fit.import.killmail.fetch-failed",
            {},
        ),
    fitImportKillmailInvalidJson: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.fitImportKillmailInvalidJson,
            "fit.import.killmail.invalid-json",
            {},
        ),
    fitImportKillmailUpstreamInvalid: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.fitImportKillmailUpstreamInvalid,
            "fit.import.killmail.upstream-invalid",
            {},
        ),
    fitImportKillmailShipUnavailable: ({ shipTypeId }: { shipTypeId: number }): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.fitImportKillmailShipUnavailable,
            "fit.import.killmail.ship-unavailable",
            {
                ship_type_id: shipTypeId,
            },
        ),
    fitImportKillmailDataUnavailable: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.fitImportKillmailDataUnavailable,
            "fit.import.killmail.data-unavailable",
            {},
        ),
    fitLinkInvalid: (): ErrorInfo => new ErrorInfo(ErrorIds.fitLinkInvalid, "fit.link.invalid", {}),
    fitLinkNotFound: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitLinkNotFound, "fit.link.not-found", {}),
    fitLinkPayloadInvalid: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitLinkPayloadInvalid, "fit.link.payload-invalid", {}),
    fitLinkVersionUnsupported: ({ version }: { version?: number } = {}): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitLinkVersionUnsupported, "fit.link.version-unsupported", {
            ...(version === undefined ? {} : { version: version }),
        }),
    fitUploadDataNotReady: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitUploadDataNotReady, "fit.upload.data-not-ready", {}),
    fitShareLoadFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.fitShareLoadFailed, "fit.share.load-failed", {}),
    nativeEngineInitializationFailed: ({ source }: { source: string }): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.nativeEngineInitializationFailed,
            "native.engine.initialization-failed",
            {
                source: source,
            },
        ),
    chatModelListingFailed: ({ provider }: { provider: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.chatModelListingFailed, "chat.model-listing.failed", {
            provider: provider,
        }),
    chatModelListingConfigInvalid: ({
        provider,
        field,
    }: {
        provider: string;
        field?: string;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.chatModelListingConfigInvalid, "chat.config.invalid", {
            provider: provider,
            ...(field === undefined ? {} : { field: field }),
        }),
    chatSessionConfigInvalid: ({
        provider,
        field,
    }: {
        provider: string;
        field?: string;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.chatSessionConfigInvalid, "chat.config.invalid", {
            provider: provider,
            ...(field === undefined ? {} : { field: field }),
        }),
    chatCompletionFailed: ({ provider }: { provider: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.chatCompletionFailed, "chat.completion.failed", {
            provider: provider,
        }),
    chatStreamFailed: ({ provider }: { provider: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.chatStreamFailed, "chat.stream.failed", {
            provider: provider,
        }),
    catalogNotFound: ({ path }: { path: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.catalogNotFound, "catalog.not-found", {
            path: path,
        }),
    catalogHttpError: ({ path, statusCode }: { path: string; statusCode?: number }): ErrorInfo =>
        new ErrorInfo(ErrorIds.catalogHttpError, "catalog.http-error", {
            path: path,
            ...(statusCode === undefined ? {} : { status_code: statusCode }),
        }),
    catalogSchemaError: ({ path }: { path: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.catalogSchemaError, "catalog.schema-error", {
            path: path,
        }),
    resourceIndexUnsupported: ({
        formatVersion,
        maxSupported,
    }: {
        formatVersion: number;
        maxSupported: number;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.resourceIndexUnsupported, "resource-index.unsupported", {
            format_version: formatVersion,
            max_supported: maxSupported,
        }),
    resourceIndexLegacy: ({
        formatVersion,
        minSupported,
    }: {
        formatVersion: number;
        minSupported: number;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.resourceIndexLegacy, "resource-index.legacy-format", {
            format_version: formatVersion,
            min_supported: minSupported,
        }),
    provisioningCheckoutFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.provisioningCheckoutFailed, "provisioning.checkout-failed", {}),
    generationNavigationSchema: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.generationNavigationSchema, "generation.navigation.schema", {}),
    welcomeProvisioningCheckoutFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.welcomeProvisioningCheckoutFailed,
            "welcome.provisioning.checkout-failed",
            {},
        ),
    provisioningBlobsIncomplete: ({ count }: { count: number }): ErrorInfo =>
        new ErrorInfo(ErrorIds.provisioningBlobsIncomplete, "provisioning.blobs-incomplete", {
            count: count,
        }),
    welcomeProvisioningIncomplete: ({
        blobCount,
        serverCount,
    }: {
        blobCount: number;
        serverCount: number;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.welcomeProvisioningIncomplete, "welcome.provisioning.incomplete", {
            blob_count: blobCount,
            server_count: serverCount,
        }),
    provisioningIndexInvalid: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.provisioningIndexInvalid, "provisioning.index-invalid", {}),
    welcomeProvisioningIndexInvalid: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.welcomeProvisioningIndexInvalid,
            "welcome.provisioning.index-invalid",
            {},
        ),
    channelCatalogInvalid: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.channelCatalogInvalid, "app.storage.channel-catalog-invalid", {}),
    channelCatalogMissing: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.channelCatalogMissing, "app.storage.channel-catalog-missing", {}),
    channelCatalogWriteFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.channelCatalogWriteFailed,
            "app.storage.channel-catalog-write-failed",
            {},
        ),
    checkoutNotFound: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.checkoutNotFound, "app.storage.checkout-not-found", {}),
    checkoutServerUnavailable: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.checkoutServerUnavailable,
            "app.storage.checkout-server-unavailable",
            {},
        ),
    checkoutHistoryUnavailable: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.checkoutHistoryUnavailable,
            "app.storage.checkout-history-unavailable",
            {},
        ),
    checkoutUpdateDataUnavailable: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.checkoutUpdateDataUnavailable,
            "app.storage.checkout-update-data-unavailable",
            {},
        ),
    checkoutUpdateDownloadFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.checkoutUpdateDownloadFailed,
            "app.storage.checkout-update-download-failed",
            {},
        ),
    checkoutResourceIndexInvalid: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.checkoutResourceIndexInvalid,
            "app.storage.checkout-resource-index-invalid",
            {},
        ),
    repositoryRegistryCorrupt: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.repositoryRegistryCorrupt,
            "app.storage.repository-registry-corrupt",
            {},
        ),
    repositoryInitializationFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.repositoryInitializationFailed,
            "app.storage.repository-initialization-failed",
            {},
        ),
    releaseIndexInvalid: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.releaseIndexInvalid, "app.storage.release-index-invalid", {}),
    repositorySchemaWriteFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.repositorySchemaWriteFailed,
            "app.storage.repository-schema-write-failed",
            {},
        ),
    repositoryClearFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.repositoryClearFailed, "app.storage.repository-clear-failed", {}),
    repositoryMigrationFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.repositoryMigrationFailed,
            "app.storage.repository-migration-failed",
            {},
        ),
    appUpdateNoArtifact: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateNoArtifact, "app.update.no-artifact", {}),
    appUpdateNoAndroidApk: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateNoAndroidApk, "app.update.no-artifact", {}),
    appUpdateDownloadFailed: ({ statusCode }: { statusCode?: number } = {}): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateDownloadFailed, "app.update.download-failed", {
            ...(statusCode === undefined ? {} : { status_code: statusCode }),
        }),
    appUpdateDownloadIncomplete: ({
        expectedBytes,
        receivedBytes,
    }: {
        expectedBytes: number;
        receivedBytes: number;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateDownloadIncomplete, "app.update.download-incomplete", {
            expected_bytes: expectedBytes,
            received_bytes: receivedBytes,
        }),
    appUpdateDownloadStorage: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateDownloadStorage, "app.update.download-storage", {}),
    appUpdateVerificationFailed: ({
        expectedHash,
        actualHash,
    }: {
        expectedHash?: string;
        actualHash?: string;
    } = {}): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateVerificationFailed, "app.update.verification-failed", {
            ...(expectedHash === undefined ? {} : { expected_hash: expectedHash }),
            ...(actualHash === undefined ? {} : { actual_hash: actualHash }),
        }),
    appUpdateArtifactMissing: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateArtifactMissing, "app.update.artifact-missing", {}),
    appUpdateInstallPermission: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateInstallPermission, "app.update.install-permission", {}),
    appUpdateOpenSettingsFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateOpenSettingsFailed, "app.update.open-settings-failed", {}),
    appUpdateInstallFailed: ({ code }: { code?: string } = {}): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateInstallFailed, "app.update.install-failed", {
            ...(code === undefined ? {} : { code: code }),
        }),
    appUpdateCheckFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateCheckFailed, "app.update.check-failed", {}),
    appUpdateVersionInvalid: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateVersionInvalid, "app.update.version-invalid", {}),
    appUpdateOpenLinkFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateOpenLinkFailed, "app.update.open-link-failed", {}),
    appUpdateCopyLinkFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.appUpdateCopyLinkFailed, "app.update.copy-link-failed", {}),
    appUpdateVerificationReadFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.appUpdateVerificationReadFailed,
            "app.update.verification-read-failed",
            {},
        ),
    storageRootConflict: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.storageRootConflict, "app.storage.root-conflict", {}),
    storageRootMoveFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.storageRootMoveFailed, "app.storage.root-move-failed", {}),
    storageRootPreferenceFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.storageRootPreferenceFailed,
            "app.storage.root-preference-failed",
            {},
        ),
    descriptionLinkFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.descriptionLinkFailed, "app.description.link-failed", {}),
    descriptionItemFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.descriptionItemFailed, "app.description.item-failed", {}),
    storageResetFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.storageResetFailed, "app.storage.reset-failed", {}),
    characterLoadFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.characterLoadFailed, "character.load-failed", {}),
    characterSaveFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.characterSaveFailed, "character.save-failed", {}),
    characterCreateFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.characterCreateFailed, "character.create-failed", {}),
    characterCloneFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.characterCloneFailed, "character.clone-failed", {}),
    characterDeleteFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.characterDeleteFailed, "character.delete-failed", {}),
    reportResponseInvalid: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.reportResponseInvalid, "report.response-invalid", {}),
    reportOpenLinkFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.reportOpenLinkFailed, "report.open-link-failed", {}),
    reportCopyContactFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.reportCopyContactFailed, "report.copy-contact-failed", {}),
    manualFeedbackDocumentMissing: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.manualFeedbackDocumentMissing,
            "manual.feedback-document-missing",
            {},
        ),
    localeDbDownloadUnavailable: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.localeDbDownloadUnavailable,
            "app.locale-db.download-unavailable",
            {},
        ),
    localeDbDownloadIntegrity: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.localeDbDownloadIntegrity, "app.locale-db.download-integrity", {}),
    agentDbDownloadUnavailable: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.agentDbDownloadUnavailable, "app.agent-db.download-unavailable", {}),
    agentDbDownloadIntegrity: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.agentDbDownloadIntegrity, "app.agent-db.download-integrity", {}),
    announcementBodyLoadFailed: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.announcementBodyLoadFailed, "app.announcement.body-load-failed", {}),
    dataReadinessCollectionDecodeFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.dataReadinessCollectionDecodeFailed,
            "app.data-readiness.collection-decode-failed",
            {},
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
    platformAccountBadRequest: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformAccountBadRequest, "platform.account.bad-request", {}),
    platformAccountEmailTaken: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformAccountEmailTaken, "platform.account.email-taken", {}),
    platformAccountAlreadyVerified: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformAccountAlreadyVerified,
            "platform.account.already-verified",
            {},
        ),
    platformAccountEmailUnverified: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformAccountEmailUnverified,
            "platform.account.email-unverified",
            {},
        ),
    platformAccountOtpInvalid: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformAccountOtpInvalid, "platform.account.otp-invalid", {}),
    platformAccountOtpExpired: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformAccountOtpExpired, "platform.account.otp-expired", {}),
    platformAccountRefreshTokenInvalid: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformAccountRefreshTokenInvalid,
            "platform.account.invalid-token",
            {},
        ),
    platformAccountAccessTokenInvalid: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformAccountAccessTokenInvalid,
            "platform.account.invalid-token",
            {},
        ),
    platformAccountAccessTokenStale: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformAccountAccessTokenStale,
            "platform.account.invalid-token",
            {},
        ),
    platformAccountDeregisterInvalidCredentials: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformAccountDeregisterInvalidCredentials,
            "platform.account.invalid-credentials",
            {},
        ),
    platformAccountPermissionDenied: ({ action }: { action: string }): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformAccountPermissionDenied,
            "platform.account.permission-denied",
            {
                action: action,
            },
        ),
    platformPublicBadRequest: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformPublicBadRequest, "platform.public.bad-request", {}),
    platformPublicNotFound: ({ resource }: { resource: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformPublicNotFound, "platform.public.not-found", {
            resource: resource,
        }),
    platformPublicForbidden: ({ action }: { action: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformPublicForbidden, "platform.public.forbidden", {
            action: action,
        }),
    platformPublicFitStorageRequestFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformPublicFitStorageRequestFailed,
            "platform.public.fit-storage-request-failed",
            {},
        ),
    platformFitStorageMalformedRequest: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformFitStorageMalformedRequest,
            "platform.fit-storage.bad-request",
            {},
        ),
    platformFitStorageInvalidFitStructure: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformFitStorageInvalidFitStructure,
            "platform.fit-storage.bad-request",
            {},
        ),
    platformFitStorageInvalidSnapshotHash: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformFitStorageInvalidSnapshotHash,
            "platform.fit-storage.bad-request",
            {},
        ),
    platformFitStorageSnapshotIncomplete: ({
        serverId,
        snapshotHash,
        latestSnapshotHash,
    }: {
        serverId: string;
        snapshotHash: string;
        latestSnapshotHash?: string;
    }): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformFitStorageSnapshotIncomplete,
            "platform.fit-storage.snapshot-incomplete",
            {
                server_id: serverId,
                snapshot_hash: snapshotHash,
                ...(latestSnapshotHash === undefined
                    ? {}
                    : { latest_snapshot_hash: latestSnapshotHash }),
            },
        ),
    platformFitStorageUnknownType: ({ typeId }: { typeId: number }): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformFitStorageUnknownType, "platform.fit-storage.unknown-type", {
            type_id: typeId,
        }),
    platformFitStorageValidationFailed: ({ issueCount }: { issueCount: number }): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformFitStorageValidationFailed,
            "platform.fit-storage.validation-failed",
            {
                issue_count: issueCount,
            },
        ),
    platformFitStorageFitNotFound: ({ fitHash }: { fitHash: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.platformFitStorageFitNotFound, "platform.fit-storage.not-found", {
            fit_hash: fitHash,
        }),
    platformFitStorageRouteNotFound: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.platformFitStorageRouteNotFound,
            "platform.fit-storage.not-found",
            {},
        ),
    issueRedirectInvalidJson: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.issueRedirectInvalidJson, "issue.redirect.invalid-json", {}),
    issueRedirectValidationFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.issueRedirectValidationFailed,
            "issue.redirect.validation-failed",
            {},
        ),
    issueRedirectMisconfigured: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.issueRedirectMisconfigured, "issue.redirect.misconfigured", {}),
    dataSyncAuthUnauthorized: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.dataSyncAuthUnauthorized, "data-sync.auth.unauthorized", {}),
    dataSyncUpgradeRequired: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.dataSyncUpgradeRequired, "data-sync.upgrade-required", {}),
    dataSyncSnapshotInvalidSelector: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.dataSyncSnapshotInvalidSelector,
            "data-sync.snapshot.invalid-selector",
            {},
        ),
    dataSyncFrameInvalidJson: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.dataSyncFrameInvalidJson, "data-sync.frame.invalid-json", {}),
    dataSyncFrameValidationFailed: (): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.dataSyncFrameValidationFailed,
            "data-sync.frame.validation-failed",
            {},
        ),
    dataSyncContentInvalidBase64: ({
        family,
        contentHash,
    }: {
        family: string;
        contentHash: string;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.dataSyncContentInvalidBase64, "data-sync.content.invalid-base64", {
            family: family,
            content_hash: contentHash,
        }),
    dataSyncContentHashMismatch: ({
        family,
        contentHash,
    }: {
        family: string;
        contentHash: string;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.dataSyncContentHashMismatch, "data-sync.content.hash-mismatch", {
            family: family,
            content_hash: contentHash,
        }),
    dataSyncContentMalformedIndex: ({
        family,
        contentHash,
    }: {
        family: string;
        contentHash: string;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.dataSyncContentMalformedIndex, "data-sync.content.malformed-index", {
            family: family,
            content_hash: contentHash,
        }),
    dataSyncContentMetadataMismatch: ({
        family,
        contentHash,
    }: {
        family: string;
        contentHash: string;
    }): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.dataSyncContentMetadataMismatch,
            "data-sync.content.metadata-mismatch",
            {
                family: family,
                content_hash: contentHash,
            },
        ),
    dataSyncSnapshotAlreadyComplete: ({
        serverId,
        snapshotHash,
    }: {
        serverId: string;
        snapshotHash: string;
    }): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.dataSyncSnapshotAlreadyComplete,
            "data-sync.snapshot.already-complete",
            {
                server_id: serverId,
                snapshot_hash: snapshotHash,
            },
        ),
    dataSyncRegisterDuplicateLinks: ({
        serverId,
        snapshotHash,
    }: {
        serverId: string;
        snapshotHash: string;
    }): ErrorInfo =>
        new ErrorInfo(
            ErrorIds.dataSyncRegisterDuplicateLinks,
            "data-sync.register.duplicate-links",
            {
                server_id: serverId,
                snapshot_hash: snapshotHash,
            },
        ),
    dataSyncRegisterUnknownBlobs: ({
        serverId,
        snapshotHash,
    }: {
        serverId: string;
        snapshotHash: string;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.dataSyncRegisterUnknownBlobs, "data-sync.register.unknown-blobs", {
            server_id: serverId,
            snapshot_hash: snapshotHash,
        }),
    dataSyncSnapshotIncomplete: ({
        serverId,
        snapshotHash,
        expected,
        registered,
    }: {
        serverId: string;
        snapshotHash: string;
        expected: number;
        registered: number;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.dataSyncSnapshotIncomplete, "data-sync.snapshot.incomplete", {
            server_id: serverId,
            snapshot_hash: snapshotHash,
            expected: expected,
            registered: registered,
        }),
    releaseMisconfigured: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.releaseMisconfigured, "release.misconfigured", {}),
    releaseRegistryNotFound: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.releaseRegistryNotFound, "release.registry.not-found", {}),
    releaseChannelUnavailable: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.releaseChannelUnavailable, "release.channel.unavailable", {}),
    releaseChannelNotFound: ({ channel }: { channel: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.releaseChannelNotFound, "release.channel.not-found", {
            channel: channel,
        }),
    releaseVariantNotFound: ({
        channel,
        variant,
    }: {
        channel: string;
        variant: string;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.releaseVariantNotFound, "release.variant.not-found", {
            channel: channel,
            variant: variant,
        }),
    releaseStaleContentHash: ({
        channel,
        variant,
    }: {
        channel: string;
        variant: string;
    }): ErrorInfo =>
        new ErrorInfo(ErrorIds.releaseStaleContentHash, "release.content-hash.stale", {
            channel: channel,
            variant: variant,
        }),
    releaseBlobNotFound: (): ErrorInfo =>
        new ErrorInfo(ErrorIds.releaseBlobNotFound, "release.blob.not-found", {}),
    emailFilterSubjectPrefix: ({ requiredPrefix }: { requiredPrefix: string }): ErrorInfo =>
        new ErrorInfo(ErrorIds.emailFilterSubjectPrefix, "email.filter.subject-prefix", {
            required_prefix: requiredPrefix,
        }),
};
