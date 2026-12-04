// GENERATED CODE - DO NOT EDIT BY HAND. Regenerate with `./x generate errors`.
part of "runtime.dart";

const List<ErrorDefinition> errorDefinitions = [
  ErrorDefinition(
    id: 1000,
    slug: "unexpected",
    tag: "common.unexpected",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Something went wrong",
        short:
            "The operation could not be completed. Try again or view the error details.",
      ),
      "zh": ErrorLocalizedContent(title: "出现问题", short: "操作未能完成。请重试，或查看错误详情。"),
    },
  ),
  ErrorDefinition(
    id: 1001,
    slug: "network-unavailable",
    tag: "common.network.unavailable",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Network unavailable",
        short:
            "The service could not be reached. Check your connection and try again.",
      ),
      "zh": ErrorLocalizedContent(title: "网络不可用", short: "无法连接服务。请检查网络连接后重试。"),
    },
  ),
  ErrorDefinition(
    id: 12001,
    slug: "fit-import-format-error",
    tag: "fit.import.format-error",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "line",
        type: ErrorAttributeType.uint32,
        optional: true,
        description: {
          "en":
              "The one-based input line at which format detection failed, when known.",
          "zh": "已知格式检测失败位置的一基行号。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unsupported fit format",
        short:
            "The text is not a supported fit format. Paste an EFA or EFT fit and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "不支持的配置格式",
        short: "文本不是受支持的配置格式。请粘贴 EFA 或 EFT 配置后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12002,
    slug: "fit-import-unknown-type",
    tag: "fit.import.unknown-type",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "type_name",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The unresolved type name from the imported fit.",
          "zh": "导入配置中无法解析的物品名称。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unknown item type",
        short:
            "The fit contains an unknown item: {type_name}. Update the game data and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "未知物品类型",
        short: "配置包含未知物品：{type_name}。请更新游戏数据后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12003,
    slug: "fit-import-empty-input",
    tag: "fit.import.empty-input",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Nothing to import",
        short: "Paste fit text before importing.",
      ),
      "zh": ErrorLocalizedContent(title: "没有可导入的内容", short: "请先粘贴配装文本再导入。"),
    },
  ),
  ErrorDefinition(
    id: 12004,
    slug: "fit-import-fitting-link-unsupported",
    tag: "fit.import.fitting-link-unsupported",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Fitting link not supported",
        short:
            "In-game fitting links cannot be imported yet. Export the fit as text and paste that instead.",
      ),
      "zh": ErrorLocalizedContent(
        title: "暂不支持装配链接",
        short: "暂时无法导入游戏内装配链接。请将配装导出为文本后粘贴导入。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12005,
    slug: "fit-import-efa-version-unsupported",
    tag: "fit.import.efa-version-unsupported",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "version",
        type: ErrorAttributeType.uint32,
        optional: true,
        description: {
          "en":
              "The payload format version declared by the imported text, when known.",
          "zh": "导入文本声明的数据格式版本（已知时）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unsupported EFA version",
        short:
            "This EFA export uses a newer format version. Update the app and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "不支持的 EFA 版本",
        short: "该 EFA 导出使用的格式版本较新。请更新应用后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12006,
    slug: "fit-import-efa-payload-invalid",
    tag: "fit.import.efa-payload-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Damaged EFA export",
        short:
            "The EFA export is damaged or incomplete. Export the fit again and paste the complete text.",
      ),
      "zh": ErrorLocalizedContent(
        title: "EFA 导出已损坏",
        short: "该 EFA 导出已损坏或不完整。请重新导出配装并粘贴完整文本。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12007,
    slug: "fit-import-eft-invalid",
    tag: "fit.import.eft-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid EFT text",
        short:
            "The EFT text is invalid or contains unsupported sections. Check the text and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无效的 EFT 文本",
        short: "该 EFT 文本无效或包含暂不支持的段落。请检查文本后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12008,
    slug: "fit-import-ship-unavailable",
    tag: "fit.import.ship-unavailable",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "ship_name",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The ship name from the imported fit that the game data does not contain.",
          "zh": "导入配装中当前游戏数据不含有的舰船名称。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Ship not in game data",
        short:
            "The current game data does not contain the ship {ship_name}. Update the game data and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "游戏数据中没有该舰船",
        short: "当前游戏数据中没有舰船 {ship_name}。请更新游戏数据后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12009,
    slug: "fit-import-data-unavailable",
    tag: "fit.import.data-unavailable",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Game data not ready",
        short:
            "The game data needed for import is still loading. Wait for it to finish and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "游戏数据尚未就绪",
        short: "导入所需的游戏数据仍在加载。请等待加载完成后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12010,
    slug: "fit-import-killmail-empty-input",
    tag: "fit.import.killmail.empty-input",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Nothing to import",
        short: "Paste a killmail link, ID, or JSON before importing.",
      ),
      "zh": ErrorLocalizedContent(
        title: "没有可导入的内容",
        short: "请先粘贴击毁报告链接、ID 或 JSON 再导入。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12011,
    slug: "fit-import-killmail-invalid-url",
    tag: "fit.import.killmail.invalid-url",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unrecognized killmail link",
        short:
            "The link is not a supported killboard kill URL. Paste a zKillboard kill link or a killmail ID.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法识别的击毁报告链接",
        short: "该链接不是受支持的击毁报告链接。请粘贴 zKillboard 击毁链接或击毁 ID。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12012,
    slug: "fit-import-killmail-not-found",
    tag: "fit.import.killmail.not-found",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "killmail_id",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The killmail ID the killboard does not know or has not published yet.",
          "zh": "击毁报告站点未知或尚未公开的击毁 ID。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Killmail not found",
        short:
            "Killmail {killmail_id} was not found. Very recent kills take a few minutes to appear; otherwise check the ID.",
      ),
      "zh": ErrorLocalizedContent(
        title: "未找到击毁报告",
        short: "未找到击毁报告 {killmail_id}。刚发生的击毁需要几分钟才会公开；否则请确认 ID 是否正确。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12013,
    slug: "fit-import-killmail-fetch-blocked",
    tag: "fit.import.killmail.fetch-blocked",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Killboard blocked the request",
        short:
            "The killboard blocked the app's request. Copy the killmail JSON from its page and import it as JSON instead.",
      ),
      "zh": ErrorLocalizedContent(
        title: "击毁报告站点拦截了请求",
        short: "击毁报告站点拦截了应用的请求。请在该站点页面复制击毁报告 JSON，然后改用粘贴 JSON 导入。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12014,
    slug: "fit-import-killmail-fetch-failed",
    tag: "fit.import.killmail.fetch-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Killmail fetch failed",
        short:
            "The killboard could not return the killmail. Try again later or paste the killmail JSON instead.",
      ),
      "zh": ErrorLocalizedContent(
        title: "获取击毁报告失败",
        short: "击毁报告站点未能返回该击毁报告。请稍后重试，或改为粘贴击毁报告 JSON。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12015,
    slug: "fit-import-killmail-invalid-json",
    tag: "fit.import.killmail.invalid-json",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid killmail JSON",
        short:
            "The pasted killmail JSON is invalid or incomplete. Copy the full ESI killmail JSON and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "击毁报告 JSON 无效",
        short: "粘贴的击毁报告 JSON 无效或不完整。请复制完整的 ESI 击毁报告 JSON 后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12016,
    slug: "fit-import-killmail-upstream-invalid",
    tag: "fit.import.killmail.upstream-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unexpected killboard response",
        short:
            "The killboard returned data the app could not read. Try again later or paste the killmail JSON instead.",
      ),
      "zh": ErrorLocalizedContent(
        title: "击毁报告站点响应异常",
        short: "击毁报告站点返回了无法解析的数据。请稍后重试，或改为粘贴击毁报告 JSON。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12017,
    slug: "fit-import-killmail-ship-unavailable",
    tag: "fit.import.killmail.ship-unavailable",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "ship_type_id",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The EVE type ID of the victim ship that the game data does not contain.",
          "zh": "当前游戏数据不含有的遇难舰船的 EVE 类型 ID。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Ship not in game data",
        short:
            "The current game data does not contain ship type {ship_type_id}. Update the game data and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "游戏数据中没有该舰船",
        short: "当前游戏数据中没有舰船类型 {ship_type_id}。请更新游戏数据后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12018,
    slug: "fit-import-killmail-data-unavailable",
    tag: "fit.import.killmail.data-unavailable",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Game data not ready",
        short:
            "The game data needed for import is still loading. Wait for it to finish and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "游戏数据尚未就绪",
        short: "导入所需的游戏数据仍在加载。请等待加载完成后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12019,
    slug: "fit-link-invalid",
    tag: "fit.link.invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid fit link",
        short:
            "The fit link is invalid or uses an unsupported form. Ask for a fresh share link and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无效的配置链接",
        short: "该配置链接无效或形式不受支持。请获取新的分享链接后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12020,
    slug: "fit-link-not-found",
    tag: "fit.link.not-found",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Shared fit not found",
        short:
            "The shared fit no longer exists on the platform. Ask the author to share it again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "未找到分享的配置",
        short: "该分享配置在平台上已不存在。请让作者重新分享。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12021,
    slug: "fit-link-payload-invalid",
    tag: "fit.link.payload-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Damaged fit link",
        short:
            "The fit link payload could not be decoded. Ask for a fresh share link and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "配置链接已损坏",
        short: "无法解析该配置链接的内容。请获取新的分享链接后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12022,
    slug: "fit-link-version-unsupported",
    tag: "fit.link.version-unsupported",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "version",
        type: ErrorAttributeType.uint32,
        optional: true,
        description: {
          "en": "The payload format version declared by the link, when known.",
          "zh": "链接声明的数据格式版本（已知时）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unsupported fit link version",
        short:
            "This fit link was created by a newer app version. Update the app and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "不支持的配置链接版本",
        short: "该配置链接来自较新的应用版本。请更新应用后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12101,
    slug: "fit-upload-data-not-ready",
    tag: "fit.upload.data-not-ready",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Data not ready",
        short:
            "The game data snapshot is not ready yet. Wait for the data update to finish and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "数据尚未就绪",
        short: "游戏数据快照尚未就绪。请等待数据更新完成后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 12102,
    slug: "fit-share-load-failed",
    tag: "fit.share.load-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Fit unavailable",
        short:
            "This fit could not be loaded for sharing. It may have been deleted, or its data is unreadable.",
      ),
      "zh": ErrorLocalizedContent(
        title: "配置不可用",
        short: "无法加载该配置用于分享。配置可能已被删除，或数据无法读取。",
      ),
    },
  ),
  ErrorDefinition(
    id: 20001,
    slug: "native-engine-initialization-failed",
    tag: "native.engine.initialization-failed",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "source",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The native initialization input kind, either files or bytes.",
          "zh": "原生初始化输入类型，为文件或字节数据。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Fitting engine unavailable",
        short:
            "The native fitting engine could not read its game data. Update the data and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "配装引擎不可用",
        short: "原生配装引擎无法读取游戏数据。请更新数据后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 20002,
    slug: "chat-model-listing-failed",
    tag: "chat.model-listing.failed",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "provider",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The chat provider kind: openai, anthropic, or deepseek.",
          "zh": "聊天提供商类型：openai、anthropic 或 deepseek。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Model list unavailable",
        short:
            "The model list could not be loaded from the provider. Check the API key, base URL, and network connection, then try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "模型列表不可用",
        short: "无法从提供商加载模型列表。请检查 API 密钥、Base URL 和网络连接后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 20003,
    slug: "chat-model-listing-config-invalid",
    tag: "chat.config.invalid",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "provider",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The chat provider kind: openai, anthropic, or deepseek.",
          "zh": "聊天提供商类型：openai、anthropic 或 deepseek。",
        },
      ),
      ErrorAttributeDefinition(
        name: "field",
        type: ErrorAttributeType.string,
        optional: true,
        description: {
          "en":
              "The configuration field that failed validation, when known: api_key or proxy_url.",
          "zh": "未通过验证的配置字段（已知时）：api_key 或 proxy_url。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid model list configuration",
        short:
            "The model list request could not be prepared. Check the API key, base URL, and proxy settings, then try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "模型列表配置无效",
        short: "无法准备模型列表请求。请检查 API 密钥、Base URL 和代理设置后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 20004,
    slug: "chat-session-config-invalid",
    tag: "chat.config.invalid",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "provider",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The chat provider kind: openai, anthropic, or deepseek.",
          "zh": "聊天提供商类型：openai、anthropic 或 deepseek。",
        },
      ),
      ErrorAttributeDefinition(
        name: "field",
        type: ErrorAttributeType.string,
        optional: true,
        description: {
          "en":
              "The configuration field that failed validation, when known: api_key, model, or proxy_url.",
          "zh": "未通过验证的配置字段（已知时）：api_key、model 或 proxy_url。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid chat configuration",
        short:
            "The chat configuration is invalid. Check the API key, model, and proxy settings, then try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "聊天配置无效",
        short: "聊天配置无效。请检查 API 密钥、模型和代理设置后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 20005,
    slug: "chat-completion-failed",
    tag: "chat.completion.failed",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "provider",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The chat provider kind: openai, anthropic, or deepseek.",
          "zh": "聊天提供商类型：openai、anthropic 或 deepseek。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Chat request failed",
        short:
            "The chat request failed. Check the API key, model, base URL, and network connection, then try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "聊天请求失败",
        short: "聊天请求失败。请检查 API 密钥、模型、Base URL 和网络连接后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 20006,
    slug: "chat-stream-failed",
    tag: "chat.stream.failed",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "provider",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The chat provider kind: openai, anthropic, or deepseek.",
          "zh": "聊天提供商类型：openai、anthropic 或 deepseek。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Chat response interrupted",
        short:
            "The chat response could not be completed. Check the network connection and provider settings, then try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "聊天响应中断",
        short: "聊天响应未能完成。请检查网络连接和提供商设置后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21001,
    slug: "catalog-not-found",
    tag: "catalog.not-found",
    severity: ErrorSeverity.error,
    httpStatus: 404,
    attributes: [
      ErrorAttributeDefinition(
        name: "path",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The repository-relative path of the catalog resource that was not found.",
          "zh": "未找到的目录资源的仓库相对路径。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Data not found",
        short:
            "The requested game data was not found on the content server. The channel may not have published it yet.",
      ),
      "zh": ErrorLocalizedContent(
        title: "未找到数据",
        short: "内容服务器上未找到请求的游戏数据。该频道可能尚未发布此内容。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21002,
    slug: "catalog-http-error",
    tag: "catalog.http-error",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "path",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The repository-relative path of the catalog resource that failed.",
          "zh": "请求失败的目录资源的仓库相对路径。",
        },
      ),
      ErrorAttributeDefinition(
        name: "status_code",
        type: ErrorAttributeType.uint32,
        optional: true,
        description: {
          "en":
              "The HTTP status code returned by the content server, when known.",
          "zh": "内容服务器返回的 HTTP 状态码（已知时）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Content server error",
        short: "The content server returned an error. Try again later.",
      ),
      "zh": ErrorLocalizedContent(title: "内容服务器错误", short: "内容服务器返回了错误。请稍后重试。"),
    },
  ),
  ErrorDefinition(
    id: 21003,
    slug: "catalog-schema-error",
    tag: "catalog.schema-error",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "path",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The repository-relative path of the catalog resource that could not be decoded.",
          "zh": "无法解码的目录资源的仓库相对路径。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unreadable server data",
        short:
            "The content server returned data this app cannot read. Update the app or try again later.",
      ),
      "zh": ErrorLocalizedContent(
        title: "服务器数据无法读取",
        short: "内容服务器返回了当前应用无法读取的数据。请更新应用或稍后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21004,
    slug: "resource-index-unsupported",
    tag: "resource-index.unsupported",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "format_version",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The resource index format version carried by the rejected data.",
          "zh": "被拒绝数据携带的资源索引格式版本。",
        },
      ),
      ErrorAttributeDefinition(
        name: "max_supported",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en": "The maximum resource index format version this app supports.",
          "zh": "当前应用支持的最高资源索引格式版本。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Game data format not supported",
        short:
            "This channel's game data uses format v{format_version}, newer than the supported v{max_supported}. Update the app to continue.",
      ),
      "zh": ErrorLocalizedContent(
        title: "游戏数据格式不受支持",
        short:
            "该频道的游戏数据格式为 v{format_version}，高于当前应用支持的 v{max_supported}。请更新应用后继续。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21005,
    slug: "resource-index-legacy",
    tag: "resource-index.legacy-format",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "format_version",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The resource index format version carried by the rejected data.",
          "zh": "被拒绝数据携带的资源索引格式版本。",
        },
      ),
      ErrorAttributeDefinition(
        name: "min_supported",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The minimum resource index format version the web app accepts.",
          "zh": "网页版应用接受的最低资源索引格式版本。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Game data format too old",
        short:
            "This channel's game data uses format v{format_version}. The web app needs v{min_supported} or later. Use the desktop app or wait for the channel to update.",
      ),
      "zh": ErrorLocalizedContent(
        title: "游戏数据格式过旧",
        short:
            "该频道的游戏数据格式为 v{format_version}，网页版需要 v{min_supported} 或更高版本。请使用桌面应用或等待频道更新。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21006,
    slug: "provisioning-checkout-failed",
    tag: "provisioning.checkout-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Setup could not finish",
        short:
            "The downloaded game data could not be set up. Go back and select the game data again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法完成安装",
        short: "下载的游戏数据无法完成安装。请返回并重新选择游戏数据。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21007,
    slug: "generation-navigation-schema",
    tag: "generation.navigation.schema",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unreadable channel data",
        short:
            "The channel returned an invalid server or resource index. Try another channel or wait for it to be republished.",
      ),
      "zh": ErrorLocalizedContent(
        title: "频道数据无法读取",
        short: "频道返回了无效的服务器或资源索引。请选择其他频道，或等待该频道重新发布。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21008,
    slug: "welcome-provisioning-checkout-failed",
    tag: "welcome.provisioning.checkout-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Setup could not finish",
        short:
            "Setup could not create a local checkout. Go back and select the game data again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法完成安装",
        short: "安装向导无法创建本地检出。请返回并重新选择游戏数据。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21009,
    slug: "provisioning-blobs-incomplete",
    tag: "provisioning.blobs-incomplete",
    severity: ErrorSeverity.warning,
    attributes: [
      ErrorAttributeDefinition(
        name: "count",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The number of resource blobs that could not be downloaded or stored.",
          "zh": "无法下载或保存的资源数量。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Some resources are missing",
        short:
            "The checkout was created with {count} missing resources. Use verify and repair in data settings to download them.",
      ),
      "zh": ErrorLocalizedContent(
        title: "部分资源缺失",
        short: "检出已创建，但有 {count} 个资源缺失。请在数据设置中使用校验与修复下载缺失资源。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21010,
    slug: "welcome-provisioning-incomplete",
    tag: "welcome.provisioning.incomplete",
    severity: ErrorSeverity.warning,
    attributes: [
      ErrorAttributeDefinition(
        name: "blob_count",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The number of missing resource blobs after welcome provisioning.",
          "zh": "欢迎向导安装后缺失的资源数量。",
        },
      ),
      ErrorAttributeDefinition(
        name: "server_count",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The number of selected servers whose checkouts could not be created.",
          "zh": "所选服务器中无法创建检出的数量。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Setup partially completed",
        short:
            "Setup finished with {blob_count} missing resources and {server_count} unavailable servers. Use data settings to repair resources or add the remaining servers.",
      ),
      "zh": ErrorLocalizedContent(
        title: "安装部分完成",
        short:
            "安装已完成，但有 {blob_count} 个资源缺失、{server_count} 个服务器未能安装。请在数据设置中修复资源或添加剩余服务器。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21011,
    slug: "provisioning-index-invalid",
    tag: "provisioning.index-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unreadable game data index",
        short:
            "The checkout's resource index could not be decoded. Select another server or wait for the channel to be republished.",
      ),
      "zh": ErrorLocalizedContent(
        title: "游戏数据索引无法读取",
        short: "无法解码检出的资源索引。请选择其他服务器，或等待频道重新发布。",
      ),
    },
  ),
  ErrorDefinition(
    id: 21012,
    slug: "welcome-provisioning-index-invalid",
    tag: "welcome.provisioning.index-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unreadable setup data",
        short:
            "The welcome wizard could not decode a resource index. Go back and select another server or channel.",
      ),
      "zh": ErrorLocalizedContent(
        title: "安装数据无法读取",
        short: "欢迎向导无法解码资源索引。请返回并选择其他服务器或频道。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22001,
    slug: "channel-catalog-invalid",
    tag: "app.storage.channel-catalog-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Channel data is invalid",
        short: "The channel data could not be read. Try again later.",
      ),
      "zh": ErrorLocalizedContent(title: "频道数据无效", short: "无法读取频道数据。请稍后重试。"),
    },
  ),
  ErrorDefinition(
    id: 22002,
    slug: "channel-catalog-missing",
    tag: "app.storage.channel-catalog-missing",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Channel data is unavailable",
        short:
            "The requested channel data is unavailable. Check the selected channel and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "频道数据不可用",
        short: "请求的频道数据不可用。请检查所选频道后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22003,
    slug: "channel-catalog-write-failed",
    tag: "app.storage.channel-catalog-write-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Channel data could not be saved",
        short:
            "Channel data could not be saved on this device. Check available storage and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法保存频道数据",
        short: "无法在此设备上保存频道数据。请检查可用存储空间后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22010,
    slug: "checkout-not-found",
    tag: "app.storage.checkout-not-found",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Data checkout is unavailable",
        short:
            "This data checkout is no longer available. Refresh the checkout list and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "数据检出不可用",
        short: "此数据检出已不可用。请刷新检出列表后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22011,
    slug: "checkout-server-unavailable",
    tag: "app.storage.checkout-server-unavailable",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Server data is unavailable",
        short:
            "Server data is missing from the selected generation. Refresh channel data and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "服务器数据不可用",
        short: "所选版本中缺少服务器数据。请刷新频道数据后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22012,
    slug: "checkout-history-unavailable",
    tag: "app.storage.checkout-history-unavailable",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Update history is unavailable",
        short:
            "The channel update history is unavailable. Retry the check later.",
      ),
      "zh": ErrorLocalizedContent(
        title: "更新历史不可用",
        short: "频道更新历史不可用。请稍后重试检查。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22013,
    slug: "checkout-update-data-unavailable",
    tag: "app.storage.checkout-update-data-unavailable",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Update data is unavailable",
        short:
            "Required update data could not be loaded. Check your connection and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "更新数据不可用",
        short: "无法加载所需的更新数据。请检查网络连接后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22014,
    slug: "checkout-update-download-failed",
    tag: "app.storage.checkout-update-download-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Data update failed",
        short:
            "Some required game data could not be downloaded. Check your connection and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "数据更新失败",
        short: "无法下载部分所需游戏数据。请检查网络连接后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22015,
    slug: "checkout-resource-index-invalid",
    tag: "app.storage.checkout-resource-index-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Resource data is unavailable",
        short:
            "The resource index is missing or invalid. Refresh channel data and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "资源数据不可用",
        short: "资源索引缺失或无效。请刷新频道数据后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22016,
    slug: "repository-registry-corrupt",
    tag: "app.storage.repository-registry-corrupt",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Data repository needs attention",
        short:
            "The local checkout registry could not be read. Restore the data or contact support.",
      ),
      "zh": ErrorLocalizedContent(
        title: "数据仓库需要处理",
        short: "无法读取本地检出注册表。请恢复数据或联系支持人员。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22017,
    slug: "repository-initialization-failed",
    tag: "app.storage.repository-initialization-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Data repository could not start",
        short:
            "The local data repository could not be initialized. Check available storage and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "数据仓库无法启动",
        short: "无法初始化本地数据仓库。请检查可用存储空间后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22018,
    slug: "release-index-invalid",
    tag: "app.storage.release-index-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Release information is invalid",
        short:
            "The release information could not be read. Try checking for updates again later.",
      ),
      "zh": ErrorLocalizedContent(
        title: "版本信息无效",
        short: "无法读取版本信息。请稍后重新检查更新。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22019,
    slug: "repository-schema-write-failed",
    tag: "app.storage.repository-schema-write-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Storage could not be activated",
        short:
            "The storage version marker could not be saved. Check available storage and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法启用存储",
        short: "无法保存存储版本标记。请检查可用存储空间后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22020,
    slug: "repository-clear-failed",
    tag: "app.storage.repository-clear-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Storage could not be cleared",
        short:
            "Some downloaded data could not be cleared. Check storage permissions and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法清理存储",
        short: "无法清理部分已下载数据。请检查存储权限后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 22021,
    slug: "repository-migration-failed",
    tag: "app.storage.repository-migration-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Data migration is incomplete",
        short:
            "Some legacy data could not be migrated. Check available storage and retry migration.",
      ),
      "zh": ErrorLocalizedContent(
        title: "数据迁移未完成",
        short: "部分旧数据无法迁移。请检查可用存储空间后重试迁移。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23001,
    slug: "app-update-no-artifact",
    tag: "app.update.no-artifact",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "No update download available",
        short:
            "No compatible app update download is available for this device.",
      ),
      "zh": ErrorLocalizedContent(title: "没有可用的更新下载", short: "此设备没有兼容的应用更新下载。"),
    },
  ),
  ErrorDefinition(
    id: 23002,
    slug: "app-update-no-android-apk",
    tag: "app.update.no-artifact",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "No Android APK available",
        short:
            "This release does not include an Android APK. Download it manually or wait for a release with Android artifacts.",
      ),
      "zh": ErrorLocalizedContent(
        title: "没有 Android APK",
        short: "此版本不包含 Android APK。请手动下载，或等待包含 Android 产物的版本。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23003,
    slug: "app-update-download-failed",
    tag: "app.update.download-failed",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "status_code",
        type: ErrorAttributeType.uint32,
        optional: true,
        description: {
          "en":
              "The HTTP response status code of the failed download, when a response was received.",
          "zh": "下载失败时收到的 HTTP 响应状态码（如果收到了响应）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Update download failed",
        short:
            "The app update could not be downloaded. Check your connection and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "更新下载失败",
        short: "无法下载应用更新。请检查网络连接后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23004,
    slug: "app-update-download-incomplete",
    tag: "app.update.download-incomplete",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "expected_bytes",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en": "The expected size of the update artifact in bytes.",
          "zh": "更新产物的预期大小（字节）。",
        },
      ),
      ErrorAttributeDefinition(
        name: "received_bytes",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The number of bytes actually received before the download ended.",
          "zh": "下载结束前实际收到的字节数。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Incomplete update download",
        short:
            "The update download ended early ({received_bytes} of {expected_bytes} bytes). Try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "更新下载不完整",
        short: "更新下载提前结束（{received_bytes}/{expected_bytes} 字节）。请重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23005,
    slug: "app-update-download-storage",
    tag: "app.update.download-storage",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Could not save the update",
        short:
            "The update could not be written to device storage. Free up space and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法保存更新",
        short: "无法将更新写入设备存储。请释放存储空间后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23006,
    slug: "app-update-verification-failed",
    tag: "app.update.verification-failed",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "expected_hash",
        type: ErrorAttributeType.string,
        optional: true,
        description: {
          "en":
              "The SHA-256 content hash the update artifact was expected to match.",
          "zh": "更新产物预期匹配的 SHA-256 内容哈希。",
        },
      ),
      ErrorAttributeDefinition(
        name: "actual_hash",
        type: ErrorAttributeType.string,
        optional: true,
        description: {
          "en":
              "The SHA-256 content hash computed from the downloaded artifact.",
          "zh": "从下载的更新产物计算得到的 SHA-256 内容哈希。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Update verification failed",
        short:
            "The downloaded update did not pass integrity verification. Download it again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "更新校验失败",
        short: "下载的更新未通过完整性校验。请重新下载。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23007,
    slug: "app-update-artifact-missing",
    tag: "app.update.artifact-missing",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Update file missing",
        short:
            "The downloaded update file could not be found. Download the update again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "更新文件缺失",
        short: "找不到已下载的更新文件。请重新下载更新。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23008,
    slug: "app-update-install-permission",
    tag: "app.update.install-permission",
    severity: ErrorSeverity.warning,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Install permission required",
        short:
            "Allow installing apps from this source to update the app, then try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "需要安装权限",
        short: "请允许来自此来源的应用安装以更新应用，然后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23009,
    slug: "app-update-open-settings-failed",
    tag: "app.update.open-settings-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Could not open settings",
        short:
            "The system settings page could not be opened. Open the app install permission settings manually and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法打开设置",
        short: "无法打开系统设置页面。请手动打开应用安装权限设置后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23010,
    slug: "app-update-install-failed",
    tag: "app.update.install-failed",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "code",
        type: ErrorAttributeType.string,
        optional: true,
        description: {
          "en":
              "The platform installer error code reported for the failed installation, when available.",
          "zh": "平台安装程序为失败安装报告的错误代码（如果可用）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Update install failed",
        short:
            "The system could not install the downloaded update. Try again or install the downloaded APK manually.",
      ),
      "zh": ErrorLocalizedContent(
        title: "更新安装失败",
        short: "系统无法安装下载的更新。请重试，或手动安装已下载的 APK。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23011,
    slug: "app-update-check-failed",
    tag: "app.update.check-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Update check failed",
        short:
            "The app release information could not be refreshed. Try checking for updates again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "更新检查失败",
        short: "无法刷新应用版本信息。请重新检查更新。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23012,
    slug: "app-update-version-invalid",
    tag: "app.update.version-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "App versions could not be compared",
        short:
            "The installed or published app version is invalid. Refresh the release information or use a supported app build.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法比较应用版本",
        short: "已安装或已发布的应用版本无效。请刷新版本信息，或使用受支持的应用构建。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23013,
    slug: "app-update-open-link-failed",
    tag: "app.update.open-link-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Could not open the update download",
        short:
            "The browser could not open the update link. Copy the link and open it manually.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法打开更新下载",
        short: "浏览器无法打开更新链接。请复制链接后手动打开。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23014,
    slug: "app-update-copy-link-failed",
    tag: "app.update.copy-link-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Could not copy the update link",
        short:
            "The update link could not be copied to the clipboard. Try again or open the download in a browser.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法复制更新链接",
        short: "无法将更新链接复制到剪贴板。请重试，或在浏览器中打开下载。",
      ),
    },
  ),
  ErrorDefinition(
    id: 23015,
    slug: "app-update-verification-read-failed",
    tag: "app.update.verification-read-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Could not read the update for verification",
        short:
            "The downloaded update could not be read for verification. Check device storage and download the update again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法读取更新进行校验",
        short: "无法读取已下载的更新进行校验。请检查设备存储并重新下载更新。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24001,
    slug: "storage-root-conflict",
    tag: "app.storage.root-conflict",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Storage destination contains app data",
        short:
            "The selected folder already contains app storage folders. Choose an empty destination and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "存储目标已包含应用数据",
        short: "所选文件夹已包含应用存储文件夹。请选择空的目标文件夹后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24002,
    slug: "storage-root-move-failed",
    tag: "app.storage.root-move-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Storage move failed",
        short:
            "App data could not be moved to the selected folder. Check folder access and free space, then retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "存储移动失败",
        short: "无法将应用数据移动到所选文件夹。请检查文件夹权限和可用空间后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24003,
    slug: "storage-root-preference-failed",
    tag: "app.storage.root-preference-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Storage location could not be saved",
        short:
            "The storage location preference could not be saved. Check access to the default app support folder before restarting.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法保存存储位置",
        short: "无法保存存储位置偏好设置。请在重启前检查默认应用支持文件夹的访问权限。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24006,
    slug: "description-link-failed",
    tag: "app.description.link-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Description link could not be opened",
        short:
            "The external link in this description could not be opened. Check that a browser is available and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法打开描述中的链接",
        short: "无法打开此描述中的外部链接。请检查是否有可用浏览器后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24007,
    slug: "description-item-failed",
    tag: "app.description.item-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Referenced item could not be opened",
        short:
            "The item linked from this description could not be opened. Check the installed game data and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法打开引用的物品",
        short: "无法打开此描述中链接的物品。请检查已安装的游戏数据后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24008,
    slug: "storage-reset-failed",
    tag: "app.storage.reset-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Storage reset failed",
        short:
            "App storage could not be fully reset or the app could not restart. Close other app instances and retry.",
      ),
      "zh": ErrorLocalizedContent(
        title: "存储重置失败",
        short: "无法完全重置应用存储或重启应用。请关闭其他应用实例后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24021,
    slug: "character-load-failed",
    tag: "character.load-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Character profile could not be loaded",
        short:
            "The character profile could not be read. Reopen the profile or restore it from a backup.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法加载角色档案",
        short: "无法读取角色档案。请重新打开档案或从备份恢复。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24022,
    slug: "character-save-failed",
    tag: "character.save-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Character profile could not be saved",
        short:
            "Your character changes could not be saved. Check storage access and available space, then try saving again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法保存角色档案",
        short: "无法保存角色修改。请检查存储访问权限和可用空间，然后重试保存。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24023,
    slug: "character-create-failed",
    tag: "character.create-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Character profile could not be created",
        short:
            "The new character profile could not be stored. Check storage access and available space, then try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法创建角色档案",
        short: "无法存储新角色档案。请检查存储访问权限和可用空间，然后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24024,
    slug: "character-clone-failed",
    tag: "character.clone-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Character profile could not be copied",
        short:
            "The copied character profile could not be stored. Check storage access and available space, then try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法复制角色档案",
        short: "无法存储角色档案副本。请检查存储访问权限和可用空间，然后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24025,
    slug: "character-delete-failed",
    tag: "character.delete-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Character profile could not be deleted",
        short:
            "The character profile or its registry entry could not be removed. Check storage access and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法删除角色档案",
        short: "无法移除角色档案或其注册记录。请检查存储访问权限后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24026,
    slug: "report-response-invalid",
    tag: "report.response-invalid",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Report response could not be read",
        short:
            "The app could not read the report service response. Check whether your issue was created before submitting again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法读取反馈响应",
        short: "应用无法读取反馈服务响应。请先检查反馈是否已创建，再重新提交。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24027,
    slug: "report-open-link-failed",
    tag: "report.open-link-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Report link could not be opened",
        short:
            "The report link could not be opened. Check that a browser or mail application is available and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法打开反馈链接",
        short: "无法打开反馈链接。请检查是否有可用的浏览器或邮件应用，然后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24028,
    slug: "report-copy-contact-failed",
    tag: "report.copy-contact-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Contact could not be copied",
        short:
            "The report contact could not be copied to the clipboard. Check clipboard access and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法复制联系方式",
        short: "无法将反馈联系方式复制到剪贴板。请检查剪贴板访问权限后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24029,
    slug: "manual-feedback-document-missing",
    tag: "manual.feedback-document-missing",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Manual page identity is missing",
        short:
            "This feedback has no manual page identifier. Reopen feedback from the manual page and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "缺少手册页面标识",
        short: "此反馈缺少手册页面标识。请从对应手册页面重新打开反馈后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24121,
    slug: "locale-db-download-unavailable",
    tag: "app.locale-db.download-unavailable",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Language database unavailable",
        short:
            "The selected language's database is not included in the current game data. Update the game data and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "语言数据库不可用",
        short: "当前游戏数据不包含所选语言的数据库。请更新游戏数据后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24122,
    slug: "locale-db-download-integrity",
    tag: "app.locale-db.download-integrity",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Language database verification failed",
        short:
            "The downloaded language database did not pass integrity verification. Retry the download; if it keeps failing, update the game data.",
      ),
      "zh": ErrorLocalizedContent(
        title: "语言数据库校验失败",
        short: "下载的语言数据库未通过完整性校验。请重试下载；若仍失败，请更新游戏数据。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24123,
    slug: "agent-db-download-unavailable",
    tag: "app.agent-db.download-unavailable",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Assistant database unavailable",
        short:
            "The AI assistant database is not included in the current game data. Update the game data and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "助手数据库不可用",
        short: "当前游戏数据不包含 AI 助手数据库。请更新游戏数据后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24124,
    slug: "agent-db-download-integrity",
    tag: "app.agent-db.download-integrity",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Assistant database verification failed",
        short:
            "The downloaded AI assistant database did not pass integrity verification. Retry the download; if it keeps failing, update the game data.",
      ),
      "zh": ErrorLocalizedContent(
        title: "助手数据库校验失败",
        short: "下载的 AI 助手数据库未通过完整性校验。请重试下载；若仍失败，请更新游戏数据。",
      ),
    },
  ),
  ErrorDefinition(
    id: 24125,
    slug: "announcement-body-load-failed",
    tag: "app.announcement.body-load-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Announcement unavailable",
        short:
            "The announcement text could not be loaded from the server. Try again later.",
      ),
      "zh": ErrorLocalizedContent(title: "公告不可用", short: "无法从服务器加载公告内容。请稍后重试。"),
    },
  ),
  ErrorDefinition(
    id: 24126,
    slug: "data-readiness-collection-decode-failed",
    tag: "app.data-readiness.collection-decode-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Game data could not be loaded",
        short:
            "The installed game data could not be read. Retry loading it, or update the game data from data management.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法加载游戏数据",
        short: "无法读取已安装的游戏数据。请重试加载，或在数据管理中更新游戏数据。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30001,
    slug: "platform-account-invalid-credentials",
    tag: "platform.account.invalid-credentials",
    severity: ErrorSeverity.error,
    httpStatus: 401,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Sign-in failed",
        short:
            "The email address or password is incorrect. Check your credentials and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "登录失败",
        short: "邮箱地址或密码不正确。请检查登录信息后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30002,
    slug: "platform-account-rate-limited",
    tag: "platform.account.rate-limited",
    severity: ErrorSeverity.warning,
    httpStatus: 429,
    attributes: [
      ErrorAttributeDefinition(
        name: "retry_after_seconds",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en": "The number of seconds the client should wait before retrying.",
          "zh": "客户端在重试之前应等待的秒数。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Too many attempts",
        short:
            "Too many requests were made. Try again in {retry_after_seconds} seconds.",
      ),
      "zh": ErrorLocalizedContent(
        title: "尝试次数过多",
        short: "请求次数过多。请在 {retry_after_seconds} 秒后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30003,
    slug: "platform-account-bad-request",
    tag: "platform.account.bad-request",
    severity: ErrorSeverity.error,
    httpStatus: 400,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid request",
        short:
            "The request was malformed or failed validation. Check the request fields and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "请求无效",
        short: "请求格式错误或校验未通过。请检查请求字段后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30004,
    slug: "platform-account-email-taken",
    tag: "platform.account.email-taken",
    severity: ErrorSeverity.error,
    httpStatus: 409,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Email already registered",
        short:
            "An account with this email address already exists. Sign in instead, or reset the password if you lost access.",
      ),
      "zh": ErrorLocalizedContent(
        title: "邮箱已被注册",
        short: "该邮箱地址已注册账户。请直接登录；如果无法访问账户，请重置密码。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30005,
    slug: "platform-account-already-verified",
    tag: "platform.account.already-verified",
    severity: ErrorSeverity.error,
    httpStatus: 409,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Email already verified",
        short:
            "This email address is already verified. Sign in with your password instead.",
      ),
      "zh": ErrorLocalizedContent(
        title: "邮箱已验证",
        short: "该邮箱地址已完成验证。请直接使用密码登录。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30006,
    slug: "platform-account-email-unverified",
    tag: "platform.account.email-unverified",
    severity: ErrorSeverity.error,
    httpStatus: 403,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Email not verified",
        short:
            "Verify your email address before signing in. A fresh verification code is sent automatically when possible.",
      ),
      "zh": ErrorLocalizedContent(
        title: "邮箱未验证",
        short: "请先验证邮箱地址再登录。条件允许时系统会自动发送新的验证码。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30007,
    slug: "platform-account-otp-invalid",
    tag: "platform.account.otp-invalid",
    severity: ErrorSeverity.error,
    httpStatus: 401,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Incorrect code",
        short:
            "The verification code is incorrect. Check the latest email and try again; too many wrong attempts invalidate the code.",
      ),
      "zh": ErrorLocalizedContent(
        title: "验证码错误",
        short: "验证码不正确。请核对最新邮件后重试；多次输入错误会使验证码失效。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30008,
    slug: "platform-account-otp-expired",
    tag: "platform.account.otp-expired",
    severity: ErrorSeverity.error,
    httpStatus: 401,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Code expired",
        short:
            "The verification code has expired or was never issued. Request a new code and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "验证码已过期",
        short: "验证码已过期或从未签发。请重新获取验证码后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30009,
    slug: "platform-account-refresh-token-invalid",
    tag: "platform.account.invalid-token",
    severity: ErrorSeverity.error,
    httpStatus: 401,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Session expired",
        short:
            "The refresh token is invalid or expired. Sign in again to continue.",
      ),
      "zh": ErrorLocalizedContent(
        title: "会话已过期",
        short: "刷新令牌无效或已过期。请重新登录以继续使用。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30010,
    slug: "platform-account-access-token-invalid",
    tag: "platform.account.invalid-token",
    severity: ErrorSeverity.error,
    httpStatus: 401,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Sign-in required",
        short:
            "The access token is missing, invalid, or expired. Sign in again to continue.",
      ),
      "zh": ErrorLocalizedContent(
        title: "需要登录",
        short: "访问令牌缺失、无效或已过期。请重新登录以继续使用。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30011,
    slug: "platform-account-access-token-stale",
    tag: "platform.account.invalid-token",
    severity: ErrorSeverity.error,
    httpStatus: 401,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Session no longer valid",
        short:
            "This session was invalidated by an account change, such as a password reset. Sign in again to continue.",
      ),
      "zh": ErrorLocalizedContent(
        title: "会话已失效",
        short: "此会话已因账户变更（如密码重置）而失效。请重新登录以继续使用。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30012,
    slug: "platform-account-deregister-invalid-credentials",
    tag: "platform.account.invalid-credentials",
    severity: ErrorSeverity.error,
    httpStatus: 401,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Incorrect password",
        short:
            "The password is incorrect. Enter the account's current password to confirm deletion.",
      ),
      "zh": ErrorLocalizedContent(
        title: "密码不正确",
        short: "密码不正确。请输入账户当前密码以确认注销。",
      ),
    },
  ),
  ErrorDefinition(
    id: 30013,
    slug: "platform-account-permission-denied",
    tag: "platform.account.permission-denied",
    severity: ErrorSeverity.error,
    httpStatus: 403,
    attributes: [
      ErrorAttributeDefinition(
        name: "action",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The ACL action the route requires, such as post:create.",
          "zh": "该路由所需的 ACL 操作，例如 post:create。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Permission denied",
        short:
            "Your account does not have the permission required to perform this action.",
      ),
      "zh": ErrorLocalizedContent(title: "权限不足", short: "您的账户没有执行此操作所需的权限。"),
    },
  ),
  ErrorDefinition(
    id: 31001,
    slug: "platform-public-bad-request",
    tag: "platform.public.bad-request",
    severity: ErrorSeverity.error,
    httpStatus: 400,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid request",
        short:
            "The request is malformed or failed validation. Check the parameters and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "请求无效",
        short: "请求格式错误或校验未通过。请检查参数后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 31002,
    slug: "platform-public-not-found",
    tag: "platform.public.not-found",
    severity: ErrorSeverity.error,
    httpStatus: 404,
    attributes: [
      ErrorAttributeDefinition(
        name: "resource",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The kind of resource that was not found: post, fit, comment, or ship.",
          "zh": "未找到的资源类型：post、fit、comment 或 ship。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Not found",
        short: "The requested content does not exist or was deleted.",
      ),
      "zh": ErrorLocalizedContent(title: "未找到", short: "请求的内容不存在或已被删除。"),
    },
  ),
  ErrorDefinition(
    id: 31003,
    slug: "platform-public-forbidden",
    tag: "platform.public.forbidden",
    severity: ErrorSeverity.error,
    httpStatus: 403,
    attributes: [
      ErrorAttributeDefinition(
        name: "action",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The ACL action whose resource qualifier check failed, such as post:delete.",
          "zh": "未通过资源限定符校验的 ACL 操作，例如 post:delete。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Permission denied",
        short: "Your account does not have permission to modify this content.",
      ),
      "zh": ErrorLocalizedContent(title: "权限不足", short: "您的账户没有权限修改此内容。"),
    },
  ),
  ErrorDefinition(
    id: 31004,
    slug: "platform-public-fit-storage-request-failed",
    tag: "platform.public.fit-storage-request-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Fit storage failed",
        short:
            "The fit storage service could not process the request. Try again later.",
      ),
      "zh": ErrorLocalizedContent(
        title: "配装存储服务错误",
        short: "配装存储服务无法处理该请求。请稍后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 32001,
    slug: "platform-fit-storage-malformed-request",
    tag: "platform.fit-storage.bad-request",
    severity: ErrorSeverity.error,
    httpStatus: 400,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid upload request",
        short:
            "The fit upload could not be read. Check the request and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "上传请求无效",
        short: "无法读取配装上传请求。请检查请求后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 32002,
    slug: "platform-fit-storage-invalid-fit-structure",
    tag: "platform.fit-storage.bad-request",
    severity: ErrorSeverity.error,
    httpStatus: 400,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid fit structure",
        short:
            "The fit contains invalid slots, items, or values. Fix the fit and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "配装结构无效",
        short: "配装包含无效的槽位、物品或数值。请修正配装后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 32003,
    slug: "platform-fit-storage-invalid-snapshot-hash",
    tag: "platform.fit-storage.bad-request",
    severity: ErrorSeverity.error,
    httpStatus: 400,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid snapshot identifier",
        short:
            "The requested game data snapshot identifier is malformed. Update the app and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "数据快照标识无效",
        short: "请求的游戏数据快照标识格式不正确。请更新应用后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 32004,
    slug: "platform-fit-storage-snapshot-incomplete",
    tag: "platform.fit-storage.snapshot-incomplete",
    severity: ErrorSeverity.error,
    httpStatus: 409,
    attributes: [
      ErrorAttributeDefinition(
        name: "server_id",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The game server the fit was uploaded for.",
          "zh": "配装上传所属的游戏服务器。",
        },
      ),
      ErrorAttributeDefinition(
        name: "snapshot_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The requested game data snapshot hash that is not available.",
          "zh": "请求的游戏数据快照哈希（当前不可用）。",
        },
      ),
      ErrorAttributeDefinition(
        name: "latest_snapshot_hash",
        type: ErrorAttributeType.string,
        optional: true,
        description: {
          "en":
              "The server's newest completed snapshot, offered as a fallback candidate.",
          "zh": "该服务器最新的已完成快照，作为回退候选。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Data snapshot not available",
        short:
            "The requested game data snapshot is not available on the platform. Try again later or choose a different snapshot.",
      ),
      "zh": ErrorLocalizedContent(
        title: "数据快照不可用",
        short: "平台暂未提供请求的游戏数据快照。请稍后重试或选择其他快照。",
      ),
    },
  ),
  ErrorDefinition(
    id: 32005,
    slug: "platform-fit-storage-unknown-type",
    tag: "platform.fit-storage.unknown-type",
    severity: ErrorSeverity.error,
    httpStatus: 422,
    attributes: [
      ErrorAttributeDefinition(
        name: "type_id",
        type: ErrorAttributeType.int32,
        optional: false,
        description: {
          "en":
              "The numeric type ID that has no row in the requested snapshot.",
          "zh": "在请求的快照中没有对应记录的数值类型 ID。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unknown item type",
        short:
            "The fit references an item type (ID {type_id}) that the platform's game data does not contain. Wait for the platform data to update and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "未知物品类型",
        short: "配装引用的物品类型（ID {type_id}）在平台游戏数据中不存在。请等待平台数据更新后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 32006,
    slug: "platform-fit-storage-validation-failed",
    tag: "platform.fit-storage.validation-failed",
    severity: ErrorSeverity.error,
    httpStatus: 422,
    attributes: [
      ErrorAttributeDefinition(
        name: "issue_count",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The number of error-level validation issues the engine reported.",
          "zh": "引擎报告的错误级验证问题数量。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Fit failed validation",
        short:
            "The fit failed platform validation with {issue_count} errors. Fix the fit and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "配装未通过验证",
        short: "配装未通过平台验证，共 {issue_count} 个错误。请修正配装后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 32007,
    slug: "platform-fit-storage-fit-not-found",
    tag: "platform.fit-storage.not-found",
    severity: ErrorSeverity.error,
    httpStatus: 404,
    attributes: [
      ErrorAttributeDefinition(
        name: "fit_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The fit hash that has no stored snapshot.",
          "zh": "没有已存储快照的配装哈希。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Fit not found",
        short:
            "The requested fit is not stored on the platform. Check the link or upload the fit first.",
      ),
      "zh": ErrorLocalizedContent(
        title: "配装不存在",
        short: "平台未存储请求的配装。请检查链接或先上传该配装。",
      ),
    },
  ),
  ErrorDefinition(
    id: 32008,
    slug: "platform-fit-storage-route-not-found",
    tag: "platform.fit-storage.not-found",
    severity: ErrorSeverity.error,
    httpStatus: 404,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Endpoint not found",
        short:
            "The requested platform endpoint does not exist. Update the app and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "接口不存在",
        short: "请求的平台接口不存在。请更新应用后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 33001,
    slug: "issue-redirect-invalid-json",
    tag: "issue.redirect.invalid-json",
    severity: ErrorSeverity.error,
    httpStatus: 400,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unreadable report submission",
        short:
            "The report submission could not be read. Refresh the page and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "无法读取反馈提交",
        short: "无法读取反馈提交内容。请刷新页面后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 33002,
    slug: "issue-redirect-validation-failed",
    tag: "issue.redirect.validation-failed",
    severity: ErrorSeverity.error,
    httpStatus: 400,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid report submission",
        short:
            "Some report fields are missing or invalid. Review the form and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "反馈提交无效",
        short: "部分反馈字段缺失或无效。请检查表单后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 33003,
    slug: "issue-redirect-misconfigured",
    tag: "issue.redirect.misconfigured",
    severity: ErrorSeverity.error,
    httpStatus: 500,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Report service unavailable",
        short:
            "The report service is not configured correctly. Try again later or contact the site operator.",
      ),
      "zh": ErrorLocalizedContent(
        title: "反馈服务不可用",
        short: "反馈服务配置不正确。请稍后重试或联系站点运维人员。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34001,
    slug: "data-sync-auth-unauthorized",
    tag: "data-sync.auth.unauthorized",
    severity: ErrorSeverity.error,
    httpStatus: 401,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Data sync authorization failed",
        short:
            "The data sync request did not carry a valid sync token. Check the configured token and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "数据同步授权失败",
        short: "数据同步请求未携带有效的同步令牌。请检查配置的令牌后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34002,
    slug: "data-sync-upgrade-required",
    tag: "data-sync.upgrade-required",
    severity: ErrorSeverity.error,
    httpStatus: 426,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "WebSocket upgrade required",
        short:
            "The sync endpoint only accepts WebSocket upgrade requests. Connect with a WebSocket client and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "需要 WebSocket 升级",
        short: "同步端点仅接受 WebSocket 升级请求。请使用 WebSocket 客户端连接后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34003,
    slug: "data-sync-snapshot-invalid-selector",
    tag: "data-sync.snapshot.invalid-selector",
    severity: ErrorSeverity.error,
    httpStatus: 400,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid snapshot selector",
        short:
            "The snapshot probe requires a server_id and a 64-character hexadecimal snapshot_hash. Correct the query parameters and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "快照选择器无效",
        short: "快照探测需要提供 server_id 和 64 位十六进制 snapshot_hash。请修正查询参数后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34004,
    slug: "data-sync-frame-invalid-json",
    tag: "data-sync.frame.invalid-json",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Malformed sync frame",
        short:
            "The sync frame was not valid JSON. Fix the client payload and resend the frame.",
      ),
      "zh": ErrorLocalizedContent(
        title: "同步帧格式错误",
        short: "同步帧不是有效的 JSON。请修正客户端负载后重新发送该帧。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34005,
    slug: "data-sync-frame-validation-failed",
    tag: "data-sync.frame.validation-failed",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Sync frame validation failed",
        short:
            "The sync frame failed schema validation. See the details field for the rejected fields, fix the payload, and resend the frame.",
      ),
      "zh": ErrorLocalizedContent(
        title: "同步帧校验失败",
        short: "同步帧未通过架构校验。请查看 details 字段了解被拒绝的字段，修正负载后重新发送。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34006,
    slug: "data-sync-content-invalid-base64",
    tag: "data-sync.content.invalid-base64",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "family",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The engine data family of the rejected segment.",
          "zh": "被拒绝分段的引擎数据族。",
        },
      ),
      ErrorAttributeDefinition(
        name: "content_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The declared SHA-256 content hash of the rejected segment, lowercase hex.",
          "zh": "被拒绝分段声明的 SHA-256 内容哈希（小写十六进制）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Invalid segment encoding",
        short:
            "The uploaded {family} segment is not valid base64. Re-encode the segment and resend it.",
      ),
      "zh": ErrorLocalizedContent(
        title: "分段编码无效",
        short: "上传的 {family} 分段不是有效的 base64。请重新编码该分段并重新上传。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34007,
    slug: "data-sync-content-hash-mismatch",
    tag: "data-sync.content.hash-mismatch",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "family",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The engine data family of the rejected segment.",
          "zh": "被拒绝分段的引擎数据族。",
        },
      ),
      ErrorAttributeDefinition(
        name: "content_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The declared SHA-256 content hash of the rejected segment, lowercase hex.",
          "zh": "被拒绝分段声明的 SHA-256 内容哈希（小写十六进制）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Segment hash mismatch",
        short:
            "The uploaded {family} segment does not hash to its declared content hash. Resend the segment from the source snapshot.",
      ),
      "zh": ErrorLocalizedContent(
        title: "分段哈希不匹配",
        short: "上传的 {family} 分段与其声明的内容哈希不一致。请从源快照重新发送该分段。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34008,
    slug: "data-sync-content-malformed-index",
    tag: "data-sync.content.malformed-index",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "family",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The engine data family of the rejected segment.",
          "zh": "被拒绝分段的引擎数据族。",
        },
      ),
      ErrorAttributeDefinition(
        name: "content_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The declared SHA-256 content hash of the rejected segment, lowercase hex.",
          "zh": "被拒绝分段声明的 SHA-256 内容哈希（小写十六进制）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Malformed segment index",
        short:
            "The uploaded {family} segment has a malformed entry index. Rebuild the segment and resend it.",
      ),
      "zh": ErrorLocalizedContent(
        title: "分段索引格式错误",
        short: "上传的 {family} 分段具有格式错误的条目索引。请重建该分段并重新上传。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34009,
    slug: "data-sync-content-metadata-mismatch",
    tag: "data-sync.content.metadata-mismatch",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "family",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The engine data family of the rejected segment.",
          "zh": "被拒绝分段的引擎数据族。",
        },
      ),
      ErrorAttributeDefinition(
        name: "content_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The declared SHA-256 content hash of the rejected segment, lowercase hex.",
          "zh": "被拒绝分段声明的 SHA-256 内容哈希（小写十六进制）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Segment metadata mismatch",
        short:
            "The declared entry count or id range of the uploaded {family} segment disagrees with its content. Rebuild the segment and resend it.",
      ),
      "zh": ErrorLocalizedContent(
        title: "分段元数据不匹配",
        short: "上传的 {family} 分段声明的条目数量或 ID 范围与其内容不一致。请重建该分段并重新上传。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34010,
    slug: "data-sync-snapshot-already-complete",
    tag: "data-sync.snapshot.already-complete",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "server_id",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The server whose snapshot is already frozen.",
          "zh": "其快照已被冻结的服务器。",
        },
      ),
      ErrorAttributeDefinition(
        name: "snapshot_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The snapshot hash of the frozen snapshot, lowercase hex.",
          "zh": "已冻结快照的哈希（小写十六进制）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Snapshot already complete",
        short:
            "The snapshot for {server_id} is already frozen and cannot be modified. Sync a new snapshot instead.",
      ),
      "zh": ErrorLocalizedContent(
        title: "快照已完成",
        short: "服务器 {server_id} 的快照已冻结，无法修改。请改为同步新的快照。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34011,
    slug: "data-sync-register-duplicate-links",
    tag: "data-sync.register.duplicate-links",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "server_id",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The server whose snapshot the register frame targets.",
          "zh": "注册帧目标快照所属的服务器。",
        },
      ),
      ErrorAttributeDefinition(
        name: "snapshot_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The snapshot hash the register frame targets, lowercase hex.",
          "zh": "注册帧目标快照的哈希（小写十六进制）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Duplicate segment links",
        short:
            "A register frame for {server_id} linked the same segment more than once in one family. Deduplicate the frame's links and resend it.",
      ),
      "zh": ErrorLocalizedContent(
        title: "分段链接重复",
        short: "发往 {server_id} 的注册帧在同一数据族中重复链接了同一分段。请去除重复链接后重新发送。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34012,
    slug: "data-sync-register-unknown-blobs",
    tag: "data-sync.register.unknown-blobs",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "server_id",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The server whose snapshot the register frame targets.",
          "zh": "注册帧目标快照所属的服务器。",
        },
      ),
      ErrorAttributeDefinition(
        name: "snapshot_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The snapshot hash the register frame targets, lowercase hex.",
          "zh": "注册帧目标快照的哈希（小写十六进制）。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unknown segment references",
        short:
            "A register frame for {server_id} referenced segments the server does not hold. Upload the missing segments, then register again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "未知的分段引用",
        short: "发往 {server_id} 的注册帧引用了服务器不持有的分段。请先上传缺失的分段，然后重新注册。",
      ),
    },
  ),
  ErrorDefinition(
    id: 34013,
    slug: "data-sync-snapshot-incomplete",
    tag: "data-sync.snapshot.incomplete",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "server_id",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The server whose snapshot failed the completeness check.",
          "zh": "其快照未通过完整性检查的服务器。",
        },
      ),
      ErrorAttributeDefinition(
        name: "snapshot_hash",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en":
              "The snapshot hash that failed the completeness check, lowercase hex.",
          "zh": "未通过完整性检查的快照哈希（小写十六进制）。",
        },
      ),
      ErrorAttributeDefinition(
        name: "expected",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en": "The entry count the uploader declared for the snapshot.",
          "zh": "上传方为该快照声明的条目数量。",
        },
      ),
      ErrorAttributeDefinition(
        name: "registered",
        type: ErrorAttributeType.uint32,
        optional: false,
        description: {
          "en":
              "The entry count summed over the snapshot's registered segment links.",
          "zh": "该快照已注册分段链接求和得到的条目数量。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Snapshot incomplete",
        short:
            "The snapshot for {server_id} has {registered} linked entries, but the uploader declared {expected}. Upload and link every segment, then complete again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "快照不完整",
        short:
            "服务器 {server_id} 的快照已链接 {registered} 个条目，但上传方声明为 {expected}。请上传并链接全部分段后重新完成。",
      ),
    },
  ),
  ErrorDefinition(
    id: 35001,
    slug: "release-misconfigured",
    tag: "release.misconfigured",
    severity: ErrorSeverity.error,
    httpStatus: 500,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Download service unavailable",
        short:
            "The download service is not configured correctly. Try again later or contact the site operator.",
      ),
      "zh": ErrorLocalizedContent(
        title: "下载服务不可用",
        short: "下载服务配置不正确。请稍后重试或联系站点运维人员。",
      ),
    },
  ),
  ErrorDefinition(
    id: 35002,
    slug: "release-registry-not-found",
    tag: "release.registry.not-found",
    severity: ErrorSeverity.error,
    httpStatus: 404,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "No releases published",
        short:
            "No release registry was found. The first release has not been published yet; check back later.",
      ),
      "zh": ErrorLocalizedContent(
        title: "暂无已发布版本",
        short: "未找到版本注册信息。首个版本尚未发布，请稍后再查看。",
      ),
    },
  ),
  ErrorDefinition(
    id: 35003,
    slug: "release-channel-unavailable",
    tag: "release.channel.unavailable",
    severity: ErrorSeverity.error,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Release channel unavailable",
        short:
            "One release channel could not be loaded. Other channels may still be available; try again later.",
      ),
      "zh": ErrorLocalizedContent(
        title: "发布频道不可用",
        short: "某个发布频道暂时无法加载。其他频道可能仍然可用，请稍后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 35004,
    slug: "release-channel-not-found",
    tag: "release.channel.not-found",
    severity: ErrorSeverity.error,
    httpStatus: 404,
    attributes: [
      ErrorAttributeDefinition(
        name: "channel",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The release channel from the request path.",
          "zh": "请求路径中的发布频道。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unknown release channel",
        short:
            "The release channel {channel} does not exist. Choose a different channel and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "未知的发布频道",
        short: "发布频道 {channel} 不存在。请选择其他频道后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 35005,
    slug: "release-variant-not-found",
    tag: "release.variant.not-found",
    severity: ErrorSeverity.error,
    httpStatus: 404,
    attributes: [
      ErrorAttributeDefinition(
        name: "channel",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The release channel from the request path.",
          "zh": "请求路径中的发布频道。",
        },
      ),
      ErrorAttributeDefinition(
        name: "variant",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The download variant from the request path.",
          "zh": "请求路径中的下载变体。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Unknown download variant",
        short:
            "The download variant {variant} is not available on channel {channel}. Choose a different build and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "未知的下载变体",
        short: "频道 {channel} 上没有下载变体 {variant}。请选择其他构建后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 35006,
    slug: "release-stale-content-hash",
    tag: "release.content-hash.stale",
    severity: ErrorSeverity.error,
    httpStatus: 404,
    attributes: [
      ErrorAttributeDefinition(
        name: "channel",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The release channel from the request path.",
          "zh": "请求路径中的发布频道。",
        },
      ),
      ErrorAttributeDefinition(
        name: "variant",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The download variant from the request path.",
          "zh": "请求路径中的下载变体。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Download link expired",
        short:
            "The download link for {variant} on channel {channel} is outdated. Reload the download page and try again.",
      ),
      "zh": ErrorLocalizedContent(
        title: "下载链接已过期",
        short: "频道 {channel} 上 {variant} 的下载链接已过期。请刷新下载页面后重试。",
      ),
    },
  ),
  ErrorDefinition(
    id: 35007,
    slug: "release-blob-not-found",
    tag: "release.blob.not-found",
    severity: ErrorSeverity.error,
    httpStatus: 404,
    attributes: [],
    content: {
      "en": ErrorLocalizedContent(
        title: "Download file missing",
        short:
            "The requested download file is missing from storage. Try again later or contact the site operator.",
      ),
      "zh": ErrorLocalizedContent(
        title: "下载文件缺失",
        short: "请求的下载文件在存储中缺失。请稍后重试或联系站点运维人员。",
      ),
    },
  ),
  ErrorDefinition(
    id: 36001,
    slug: "email-filter-subject-prefix",
    tag: "email.filter.subject-prefix",
    severity: ErrorSeverity.error,
    attributes: [
      ErrorAttributeDefinition(
        name: "required_prefix",
        type: ErrorAttributeType.string,
        optional: false,
        description: {
          "en": "The subject prefix the email filter requires for forwarding.",
          "zh": "邮件过滤器要求转发所需的主题前缀。",
        },
      ),
    ],
    content: {
      "en": ErrorLocalizedContent(
        title: "Email subject not accepted",
        short:
            "The email subject must start with {required_prefix}. Update the subject and resend the message.",
      ),
      "zh": ErrorLocalizedContent(
        title: "邮件主题不被接受",
        short: "邮件主题必须以 {required_prefix} 开头。请修改主题后重新发送邮件。",
      ),
    },
  ),
];

ErrorDefinition? errorDefinitionById(int id) {
  for (final definition in errorDefinitions) {
    if (definition.id == id) return definition;
  }
  return null;
}

abstract final class ErrorIds {
  static const int unexpected = 1000;
  static const int networkUnavailable = 1001;
  static const int fitImportFormatError = 12001;
  static const int fitImportUnknownType = 12002;
  static const int fitImportEmptyInput = 12003;
  static const int fitImportFittingLinkUnsupported = 12004;
  static const int fitImportEfaVersionUnsupported = 12005;
  static const int fitImportEfaPayloadInvalid = 12006;
  static const int fitImportEftInvalid = 12007;
  static const int fitImportShipUnavailable = 12008;
  static const int fitImportDataUnavailable = 12009;
  static const int fitImportKillmailEmptyInput = 12010;
  static const int fitImportKillmailInvalidUrl = 12011;
  static const int fitImportKillmailNotFound = 12012;
  static const int fitImportKillmailFetchBlocked = 12013;
  static const int fitImportKillmailFetchFailed = 12014;
  static const int fitImportKillmailInvalidJson = 12015;
  static const int fitImportKillmailUpstreamInvalid = 12016;
  static const int fitImportKillmailShipUnavailable = 12017;
  static const int fitImportKillmailDataUnavailable = 12018;
  static const int fitLinkInvalid = 12019;
  static const int fitLinkNotFound = 12020;
  static const int fitLinkPayloadInvalid = 12021;
  static const int fitLinkVersionUnsupported = 12022;
  static const int fitUploadDataNotReady = 12101;
  static const int fitShareLoadFailed = 12102;
  static const int nativeEngineInitializationFailed = 20001;
  static const int chatModelListingFailed = 20002;
  static const int chatModelListingConfigInvalid = 20003;
  static const int chatSessionConfigInvalid = 20004;
  static const int chatCompletionFailed = 20005;
  static const int chatStreamFailed = 20006;
  static const int catalogNotFound = 21001;
  static const int catalogHttpError = 21002;
  static const int catalogSchemaError = 21003;
  static const int resourceIndexUnsupported = 21004;
  static const int resourceIndexLegacy = 21005;
  static const int provisioningCheckoutFailed = 21006;
  static const int generationNavigationSchema = 21007;
  static const int welcomeProvisioningCheckoutFailed = 21008;
  static const int provisioningBlobsIncomplete = 21009;
  static const int welcomeProvisioningIncomplete = 21010;
  static const int provisioningIndexInvalid = 21011;
  static const int welcomeProvisioningIndexInvalid = 21012;
  static const int channelCatalogInvalid = 22001;
  static const int channelCatalogMissing = 22002;
  static const int channelCatalogWriteFailed = 22003;
  static const int checkoutNotFound = 22010;
  static const int checkoutServerUnavailable = 22011;
  static const int checkoutHistoryUnavailable = 22012;
  static const int checkoutUpdateDataUnavailable = 22013;
  static const int checkoutUpdateDownloadFailed = 22014;
  static const int checkoutResourceIndexInvalid = 22015;
  static const int repositoryRegistryCorrupt = 22016;
  static const int repositoryInitializationFailed = 22017;
  static const int releaseIndexInvalid = 22018;
  static const int repositorySchemaWriteFailed = 22019;
  static const int repositoryClearFailed = 22020;
  static const int repositoryMigrationFailed = 22021;
  static const int appUpdateNoArtifact = 23001;
  static const int appUpdateNoAndroidApk = 23002;
  static const int appUpdateDownloadFailed = 23003;
  static const int appUpdateDownloadIncomplete = 23004;
  static const int appUpdateDownloadStorage = 23005;
  static const int appUpdateVerificationFailed = 23006;
  static const int appUpdateArtifactMissing = 23007;
  static const int appUpdateInstallPermission = 23008;
  static const int appUpdateOpenSettingsFailed = 23009;
  static const int appUpdateInstallFailed = 23010;
  static const int appUpdateCheckFailed = 23011;
  static const int appUpdateVersionInvalid = 23012;
  static const int appUpdateOpenLinkFailed = 23013;
  static const int appUpdateCopyLinkFailed = 23014;
  static const int appUpdateVerificationReadFailed = 23015;
  static const int storageRootConflict = 24001;
  static const int storageRootMoveFailed = 24002;
  static const int storageRootPreferenceFailed = 24003;
  static const int descriptionLinkFailed = 24006;
  static const int descriptionItemFailed = 24007;
  static const int storageResetFailed = 24008;
  static const int characterLoadFailed = 24021;
  static const int characterSaveFailed = 24022;
  static const int characterCreateFailed = 24023;
  static const int characterCloneFailed = 24024;
  static const int characterDeleteFailed = 24025;
  static const int reportResponseInvalid = 24026;
  static const int reportOpenLinkFailed = 24027;
  static const int reportCopyContactFailed = 24028;
  static const int manualFeedbackDocumentMissing = 24029;
  static const int localeDbDownloadUnavailable = 24121;
  static const int localeDbDownloadIntegrity = 24122;
  static const int agentDbDownloadUnavailable = 24123;
  static const int agentDbDownloadIntegrity = 24124;
  static const int announcementBodyLoadFailed = 24125;
  static const int dataReadinessCollectionDecodeFailed = 24126;
  static const int platformAccountInvalidCredentials = 30001;
  static const int platformAccountRateLimited = 30002;
  static const int platformAccountBadRequest = 30003;
  static const int platformAccountEmailTaken = 30004;
  static const int platformAccountAlreadyVerified = 30005;
  static const int platformAccountEmailUnverified = 30006;
  static const int platformAccountOtpInvalid = 30007;
  static const int platformAccountOtpExpired = 30008;
  static const int platformAccountRefreshTokenInvalid = 30009;
  static const int platformAccountAccessTokenInvalid = 30010;
  static const int platformAccountAccessTokenStale = 30011;
  static const int platformAccountDeregisterInvalidCredentials = 30012;
  static const int platformAccountPermissionDenied = 30013;
  static const int platformPublicBadRequest = 31001;
  static const int platformPublicNotFound = 31002;
  static const int platformPublicForbidden = 31003;
  static const int platformPublicFitStorageRequestFailed = 31004;
  static const int platformFitStorageMalformedRequest = 32001;
  static const int platformFitStorageInvalidFitStructure = 32002;
  static const int platformFitStorageInvalidSnapshotHash = 32003;
  static const int platformFitStorageSnapshotIncomplete = 32004;
  static const int platformFitStorageUnknownType = 32005;
  static const int platformFitStorageValidationFailed = 32006;
  static const int platformFitStorageFitNotFound = 32007;
  static const int platformFitStorageRouteNotFound = 32008;
  static const int issueRedirectInvalidJson = 33001;
  static const int issueRedirectValidationFailed = 33002;
  static const int issueRedirectMisconfigured = 33003;
  static const int dataSyncAuthUnauthorized = 34001;
  static const int dataSyncUpgradeRequired = 34002;
  static const int dataSyncSnapshotInvalidSelector = 34003;
  static const int dataSyncFrameInvalidJson = 34004;
  static const int dataSyncFrameValidationFailed = 34005;
  static const int dataSyncContentInvalidBase64 = 34006;
  static const int dataSyncContentHashMismatch = 34007;
  static const int dataSyncContentMalformedIndex = 34008;
  static const int dataSyncContentMetadataMismatch = 34009;
  static const int dataSyncSnapshotAlreadyComplete = 34010;
  static const int dataSyncRegisterDuplicateLinks = 34011;
  static const int dataSyncRegisterUnknownBlobs = 34012;
  static const int dataSyncSnapshotIncomplete = 34013;
  static const int releaseMisconfigured = 35001;
  static const int releaseRegistryNotFound = 35002;
  static const int releaseChannelUnavailable = 35003;
  static const int releaseChannelNotFound = 35004;
  static const int releaseVariantNotFound = 35005;
  static const int releaseStaleContentHash = 35006;
  static const int releaseBlobNotFound = 35007;
  static const int emailFilterSubjectPrefix = 36001;
}

abstract final class Errors {
  static ErrorInfo unexpected() => ErrorInfo(
    id: ErrorIds.unexpected,
    tag: "common.unexpected",
    attributes: {},
  );

  static ErrorInfo networkUnavailable() => ErrorInfo(
    id: ErrorIds.networkUnavailable,
    tag: "common.network.unavailable",
    attributes: {},
  );

  static ErrorInfo fitImportFormatError({int? line}) => ErrorInfo(
    id: ErrorIds.fitImportFormatError,
    tag: "fit.import.format-error",
    attributes: {if (line != null) "line": line},
  );

  static ErrorInfo fitImportUnknownType({required String typeName}) =>
      ErrorInfo(
        id: ErrorIds.fitImportUnknownType,
        tag: "fit.import.unknown-type",
        attributes: {"type_name": typeName},
      );

  static ErrorInfo fitImportEmptyInput() => ErrorInfo(
    id: ErrorIds.fitImportEmptyInput,
    tag: "fit.import.empty-input",
    attributes: {},
  );

  static ErrorInfo fitImportFittingLinkUnsupported() => ErrorInfo(
    id: ErrorIds.fitImportFittingLinkUnsupported,
    tag: "fit.import.fitting-link-unsupported",
    attributes: {},
  );

  static ErrorInfo fitImportEfaVersionUnsupported({int? version}) => ErrorInfo(
    id: ErrorIds.fitImportEfaVersionUnsupported,
    tag: "fit.import.efa-version-unsupported",
    attributes: {if (version != null) "version": version},
  );

  static ErrorInfo fitImportEfaPayloadInvalid() => ErrorInfo(
    id: ErrorIds.fitImportEfaPayloadInvalid,
    tag: "fit.import.efa-payload-invalid",
    attributes: {},
  );

  static ErrorInfo fitImportEftInvalid() => ErrorInfo(
    id: ErrorIds.fitImportEftInvalid,
    tag: "fit.import.eft-invalid",
    attributes: {},
  );

  static ErrorInfo fitImportShipUnavailable({required String shipName}) =>
      ErrorInfo(
        id: ErrorIds.fitImportShipUnavailable,
        tag: "fit.import.ship-unavailable",
        attributes: {"ship_name": shipName},
      );

  static ErrorInfo fitImportDataUnavailable() => ErrorInfo(
    id: ErrorIds.fitImportDataUnavailable,
    tag: "fit.import.data-unavailable",
    attributes: {},
  );

  static ErrorInfo fitImportKillmailEmptyInput() => ErrorInfo(
    id: ErrorIds.fitImportKillmailEmptyInput,
    tag: "fit.import.killmail.empty-input",
    attributes: {},
  );

  static ErrorInfo fitImportKillmailInvalidUrl() => ErrorInfo(
    id: ErrorIds.fitImportKillmailInvalidUrl,
    tag: "fit.import.killmail.invalid-url",
    attributes: {},
  );

  static ErrorInfo fitImportKillmailNotFound({required int killmailId}) =>
      ErrorInfo(
        id: ErrorIds.fitImportKillmailNotFound,
        tag: "fit.import.killmail.not-found",
        attributes: {"killmail_id": killmailId},
      );

  static ErrorInfo fitImportKillmailFetchBlocked() => ErrorInfo(
    id: ErrorIds.fitImportKillmailFetchBlocked,
    tag: "fit.import.killmail.fetch-blocked",
    attributes: {},
  );

  static ErrorInfo fitImportKillmailFetchFailed() => ErrorInfo(
    id: ErrorIds.fitImportKillmailFetchFailed,
    tag: "fit.import.killmail.fetch-failed",
    attributes: {},
  );

  static ErrorInfo fitImportKillmailInvalidJson() => ErrorInfo(
    id: ErrorIds.fitImportKillmailInvalidJson,
    tag: "fit.import.killmail.invalid-json",
    attributes: {},
  );

  static ErrorInfo fitImportKillmailUpstreamInvalid() => ErrorInfo(
    id: ErrorIds.fitImportKillmailUpstreamInvalid,
    tag: "fit.import.killmail.upstream-invalid",
    attributes: {},
  );

  static ErrorInfo fitImportKillmailShipUnavailable({
    required int shipTypeId,
  }) => ErrorInfo(
    id: ErrorIds.fitImportKillmailShipUnavailable,
    tag: "fit.import.killmail.ship-unavailable",
    attributes: {"ship_type_id": shipTypeId},
  );

  static ErrorInfo fitImportKillmailDataUnavailable() => ErrorInfo(
    id: ErrorIds.fitImportKillmailDataUnavailable,
    tag: "fit.import.killmail.data-unavailable",
    attributes: {},
  );

  static ErrorInfo fitLinkInvalid() => ErrorInfo(
    id: ErrorIds.fitLinkInvalid,
    tag: "fit.link.invalid",
    attributes: {},
  );

  static ErrorInfo fitLinkNotFound() => ErrorInfo(
    id: ErrorIds.fitLinkNotFound,
    tag: "fit.link.not-found",
    attributes: {},
  );

  static ErrorInfo fitLinkPayloadInvalid() => ErrorInfo(
    id: ErrorIds.fitLinkPayloadInvalid,
    tag: "fit.link.payload-invalid",
    attributes: {},
  );

  static ErrorInfo fitLinkVersionUnsupported({int? version}) => ErrorInfo(
    id: ErrorIds.fitLinkVersionUnsupported,
    tag: "fit.link.version-unsupported",
    attributes: {if (version != null) "version": version},
  );

  static ErrorInfo fitUploadDataNotReady() => ErrorInfo(
    id: ErrorIds.fitUploadDataNotReady,
    tag: "fit.upload.data-not-ready",
    attributes: {},
  );

  static ErrorInfo fitShareLoadFailed() => ErrorInfo(
    id: ErrorIds.fitShareLoadFailed,
    tag: "fit.share.load-failed",
    attributes: {},
  );

  static ErrorInfo nativeEngineInitializationFailed({required String source}) =>
      ErrorInfo(
        id: ErrorIds.nativeEngineInitializationFailed,
        tag: "native.engine.initialization-failed",
        attributes: {"source": source},
      );

  static ErrorInfo chatModelListingFailed({required String provider}) =>
      ErrorInfo(
        id: ErrorIds.chatModelListingFailed,
        tag: "chat.model-listing.failed",
        attributes: {"provider": provider},
      );

  static ErrorInfo chatModelListingConfigInvalid({
    required String provider,
    String? field,
  }) => ErrorInfo(
    id: ErrorIds.chatModelListingConfigInvalid,
    tag: "chat.config.invalid",
    attributes: {"provider": provider, if (field != null) "field": field},
  );

  static ErrorInfo chatSessionConfigInvalid({
    required String provider,
    String? field,
  }) => ErrorInfo(
    id: ErrorIds.chatSessionConfigInvalid,
    tag: "chat.config.invalid",
    attributes: {"provider": provider, if (field != null) "field": field},
  );

  static ErrorInfo chatCompletionFailed({required String provider}) =>
      ErrorInfo(
        id: ErrorIds.chatCompletionFailed,
        tag: "chat.completion.failed",
        attributes: {"provider": provider},
      );

  static ErrorInfo chatStreamFailed({required String provider}) => ErrorInfo(
    id: ErrorIds.chatStreamFailed,
    tag: "chat.stream.failed",
    attributes: {"provider": provider},
  );

  static ErrorInfo catalogNotFound({required String path}) => ErrorInfo(
    id: ErrorIds.catalogNotFound,
    tag: "catalog.not-found",
    attributes: {"path": path},
  );

  static ErrorInfo catalogHttpError({required String path, int? statusCode}) =>
      ErrorInfo(
        id: ErrorIds.catalogHttpError,
        tag: "catalog.http-error",
        attributes: {
          "path": path,
          if (statusCode != null) "status_code": statusCode,
        },
      );

  static ErrorInfo catalogSchemaError({required String path}) => ErrorInfo(
    id: ErrorIds.catalogSchemaError,
    tag: "catalog.schema-error",
    attributes: {"path": path},
  );

  static ErrorInfo resourceIndexUnsupported({
    required int formatVersion,
    required int maxSupported,
  }) => ErrorInfo(
    id: ErrorIds.resourceIndexUnsupported,
    tag: "resource-index.unsupported",
    attributes: {
      "format_version": formatVersion,
      "max_supported": maxSupported,
    },
  );

  static ErrorInfo resourceIndexLegacy({
    required int formatVersion,
    required int minSupported,
  }) => ErrorInfo(
    id: ErrorIds.resourceIndexLegacy,
    tag: "resource-index.legacy-format",
    attributes: {
      "format_version": formatVersion,
      "min_supported": minSupported,
    },
  );

  static ErrorInfo provisioningCheckoutFailed() => ErrorInfo(
    id: ErrorIds.provisioningCheckoutFailed,
    tag: "provisioning.checkout-failed",
    attributes: {},
  );

  static ErrorInfo generationNavigationSchema() => ErrorInfo(
    id: ErrorIds.generationNavigationSchema,
    tag: "generation.navigation.schema",
    attributes: {},
  );

  static ErrorInfo welcomeProvisioningCheckoutFailed() => ErrorInfo(
    id: ErrorIds.welcomeProvisioningCheckoutFailed,
    tag: "welcome.provisioning.checkout-failed",
    attributes: {},
  );

  static ErrorInfo provisioningBlobsIncomplete({required int count}) =>
      ErrorInfo(
        id: ErrorIds.provisioningBlobsIncomplete,
        tag: "provisioning.blobs-incomplete",
        attributes: {"count": count},
      );

  static ErrorInfo welcomeProvisioningIncomplete({
    required int blobCount,
    required int serverCount,
  }) => ErrorInfo(
    id: ErrorIds.welcomeProvisioningIncomplete,
    tag: "welcome.provisioning.incomplete",
    attributes: {"blob_count": blobCount, "server_count": serverCount},
  );

  static ErrorInfo provisioningIndexInvalid() => ErrorInfo(
    id: ErrorIds.provisioningIndexInvalid,
    tag: "provisioning.index-invalid",
    attributes: {},
  );

  static ErrorInfo welcomeProvisioningIndexInvalid() => ErrorInfo(
    id: ErrorIds.welcomeProvisioningIndexInvalid,
    tag: "welcome.provisioning.index-invalid",
    attributes: {},
  );

  static ErrorInfo channelCatalogInvalid() => ErrorInfo(
    id: ErrorIds.channelCatalogInvalid,
    tag: "app.storage.channel-catalog-invalid",
    attributes: {},
  );

  static ErrorInfo channelCatalogMissing() => ErrorInfo(
    id: ErrorIds.channelCatalogMissing,
    tag: "app.storage.channel-catalog-missing",
    attributes: {},
  );

  static ErrorInfo channelCatalogWriteFailed() => ErrorInfo(
    id: ErrorIds.channelCatalogWriteFailed,
    tag: "app.storage.channel-catalog-write-failed",
    attributes: {},
  );

  static ErrorInfo checkoutNotFound() => ErrorInfo(
    id: ErrorIds.checkoutNotFound,
    tag: "app.storage.checkout-not-found",
    attributes: {},
  );

  static ErrorInfo checkoutServerUnavailable() => ErrorInfo(
    id: ErrorIds.checkoutServerUnavailable,
    tag: "app.storage.checkout-server-unavailable",
    attributes: {},
  );

  static ErrorInfo checkoutHistoryUnavailable() => ErrorInfo(
    id: ErrorIds.checkoutHistoryUnavailable,
    tag: "app.storage.checkout-history-unavailable",
    attributes: {},
  );

  static ErrorInfo checkoutUpdateDataUnavailable() => ErrorInfo(
    id: ErrorIds.checkoutUpdateDataUnavailable,
    tag: "app.storage.checkout-update-data-unavailable",
    attributes: {},
  );

  static ErrorInfo checkoutUpdateDownloadFailed() => ErrorInfo(
    id: ErrorIds.checkoutUpdateDownloadFailed,
    tag: "app.storage.checkout-update-download-failed",
    attributes: {},
  );

  static ErrorInfo checkoutResourceIndexInvalid() => ErrorInfo(
    id: ErrorIds.checkoutResourceIndexInvalid,
    tag: "app.storage.checkout-resource-index-invalid",
    attributes: {},
  );

  static ErrorInfo repositoryRegistryCorrupt() => ErrorInfo(
    id: ErrorIds.repositoryRegistryCorrupt,
    tag: "app.storage.repository-registry-corrupt",
    attributes: {},
  );

  static ErrorInfo repositoryInitializationFailed() => ErrorInfo(
    id: ErrorIds.repositoryInitializationFailed,
    tag: "app.storage.repository-initialization-failed",
    attributes: {},
  );

  static ErrorInfo releaseIndexInvalid() => ErrorInfo(
    id: ErrorIds.releaseIndexInvalid,
    tag: "app.storage.release-index-invalid",
    attributes: {},
  );

  static ErrorInfo repositorySchemaWriteFailed() => ErrorInfo(
    id: ErrorIds.repositorySchemaWriteFailed,
    tag: "app.storage.repository-schema-write-failed",
    attributes: {},
  );

  static ErrorInfo repositoryClearFailed() => ErrorInfo(
    id: ErrorIds.repositoryClearFailed,
    tag: "app.storage.repository-clear-failed",
    attributes: {},
  );

  static ErrorInfo repositoryMigrationFailed() => ErrorInfo(
    id: ErrorIds.repositoryMigrationFailed,
    tag: "app.storage.repository-migration-failed",
    attributes: {},
  );

  static ErrorInfo appUpdateNoArtifact() => ErrorInfo(
    id: ErrorIds.appUpdateNoArtifact,
    tag: "app.update.no-artifact",
    attributes: {},
  );

  static ErrorInfo appUpdateNoAndroidApk() => ErrorInfo(
    id: ErrorIds.appUpdateNoAndroidApk,
    tag: "app.update.no-artifact",
    attributes: {},
  );

  static ErrorInfo appUpdateDownloadFailed({int? statusCode}) => ErrorInfo(
    id: ErrorIds.appUpdateDownloadFailed,
    tag: "app.update.download-failed",
    attributes: {if (statusCode != null) "status_code": statusCode},
  );

  static ErrorInfo appUpdateDownloadIncomplete({
    required int expectedBytes,
    required int receivedBytes,
  }) => ErrorInfo(
    id: ErrorIds.appUpdateDownloadIncomplete,
    tag: "app.update.download-incomplete",
    attributes: {
      "expected_bytes": expectedBytes,
      "received_bytes": receivedBytes,
    },
  );

  static ErrorInfo appUpdateDownloadStorage() => ErrorInfo(
    id: ErrorIds.appUpdateDownloadStorage,
    tag: "app.update.download-storage",
    attributes: {},
  );

  static ErrorInfo appUpdateVerificationFailed({
    String? expectedHash,
    String? actualHash,
  }) => ErrorInfo(
    id: ErrorIds.appUpdateVerificationFailed,
    tag: "app.update.verification-failed",
    attributes: {
      if (expectedHash != null) "expected_hash": expectedHash,
      if (actualHash != null) "actual_hash": actualHash,
    },
  );

  static ErrorInfo appUpdateArtifactMissing() => ErrorInfo(
    id: ErrorIds.appUpdateArtifactMissing,
    tag: "app.update.artifact-missing",
    attributes: {},
  );

  static ErrorInfo appUpdateInstallPermission() => ErrorInfo(
    id: ErrorIds.appUpdateInstallPermission,
    tag: "app.update.install-permission",
    attributes: {},
  );

  static ErrorInfo appUpdateOpenSettingsFailed() => ErrorInfo(
    id: ErrorIds.appUpdateOpenSettingsFailed,
    tag: "app.update.open-settings-failed",
    attributes: {},
  );

  static ErrorInfo appUpdateInstallFailed({String? code}) => ErrorInfo(
    id: ErrorIds.appUpdateInstallFailed,
    tag: "app.update.install-failed",
    attributes: {if (code != null) "code": code},
  );

  static ErrorInfo appUpdateCheckFailed() => ErrorInfo(
    id: ErrorIds.appUpdateCheckFailed,
    tag: "app.update.check-failed",
    attributes: {},
  );

  static ErrorInfo appUpdateVersionInvalid() => ErrorInfo(
    id: ErrorIds.appUpdateVersionInvalid,
    tag: "app.update.version-invalid",
    attributes: {},
  );

  static ErrorInfo appUpdateOpenLinkFailed() => ErrorInfo(
    id: ErrorIds.appUpdateOpenLinkFailed,
    tag: "app.update.open-link-failed",
    attributes: {},
  );

  static ErrorInfo appUpdateCopyLinkFailed() => ErrorInfo(
    id: ErrorIds.appUpdateCopyLinkFailed,
    tag: "app.update.copy-link-failed",
    attributes: {},
  );

  static ErrorInfo appUpdateVerificationReadFailed() => ErrorInfo(
    id: ErrorIds.appUpdateVerificationReadFailed,
    tag: "app.update.verification-read-failed",
    attributes: {},
  );

  static ErrorInfo storageRootConflict() => ErrorInfo(
    id: ErrorIds.storageRootConflict,
    tag: "app.storage.root-conflict",
    attributes: {},
  );

  static ErrorInfo storageRootMoveFailed() => ErrorInfo(
    id: ErrorIds.storageRootMoveFailed,
    tag: "app.storage.root-move-failed",
    attributes: {},
  );

  static ErrorInfo storageRootPreferenceFailed() => ErrorInfo(
    id: ErrorIds.storageRootPreferenceFailed,
    tag: "app.storage.root-preference-failed",
    attributes: {},
  );

  static ErrorInfo descriptionLinkFailed() => ErrorInfo(
    id: ErrorIds.descriptionLinkFailed,
    tag: "app.description.link-failed",
    attributes: {},
  );

  static ErrorInfo descriptionItemFailed() => ErrorInfo(
    id: ErrorIds.descriptionItemFailed,
    tag: "app.description.item-failed",
    attributes: {},
  );

  static ErrorInfo storageResetFailed() => ErrorInfo(
    id: ErrorIds.storageResetFailed,
    tag: "app.storage.reset-failed",
    attributes: {},
  );

  static ErrorInfo characterLoadFailed() => ErrorInfo(
    id: ErrorIds.characterLoadFailed,
    tag: "character.load-failed",
    attributes: {},
  );

  static ErrorInfo characterSaveFailed() => ErrorInfo(
    id: ErrorIds.characterSaveFailed,
    tag: "character.save-failed",
    attributes: {},
  );

  static ErrorInfo characterCreateFailed() => ErrorInfo(
    id: ErrorIds.characterCreateFailed,
    tag: "character.create-failed",
    attributes: {},
  );

  static ErrorInfo characterCloneFailed() => ErrorInfo(
    id: ErrorIds.characterCloneFailed,
    tag: "character.clone-failed",
    attributes: {},
  );

  static ErrorInfo characterDeleteFailed() => ErrorInfo(
    id: ErrorIds.characterDeleteFailed,
    tag: "character.delete-failed",
    attributes: {},
  );

  static ErrorInfo reportResponseInvalid() => ErrorInfo(
    id: ErrorIds.reportResponseInvalid,
    tag: "report.response-invalid",
    attributes: {},
  );

  static ErrorInfo reportOpenLinkFailed() => ErrorInfo(
    id: ErrorIds.reportOpenLinkFailed,
    tag: "report.open-link-failed",
    attributes: {},
  );

  static ErrorInfo reportCopyContactFailed() => ErrorInfo(
    id: ErrorIds.reportCopyContactFailed,
    tag: "report.copy-contact-failed",
    attributes: {},
  );

  static ErrorInfo manualFeedbackDocumentMissing() => ErrorInfo(
    id: ErrorIds.manualFeedbackDocumentMissing,
    tag: "manual.feedback-document-missing",
    attributes: {},
  );

  static ErrorInfo localeDbDownloadUnavailable() => ErrorInfo(
    id: ErrorIds.localeDbDownloadUnavailable,
    tag: "app.locale-db.download-unavailable",
    attributes: {},
  );

  static ErrorInfo localeDbDownloadIntegrity() => ErrorInfo(
    id: ErrorIds.localeDbDownloadIntegrity,
    tag: "app.locale-db.download-integrity",
    attributes: {},
  );

  static ErrorInfo agentDbDownloadUnavailable() => ErrorInfo(
    id: ErrorIds.agentDbDownloadUnavailable,
    tag: "app.agent-db.download-unavailable",
    attributes: {},
  );

  static ErrorInfo agentDbDownloadIntegrity() => ErrorInfo(
    id: ErrorIds.agentDbDownloadIntegrity,
    tag: "app.agent-db.download-integrity",
    attributes: {},
  );

  static ErrorInfo announcementBodyLoadFailed() => ErrorInfo(
    id: ErrorIds.announcementBodyLoadFailed,
    tag: "app.announcement.body-load-failed",
    attributes: {},
  );

  static ErrorInfo dataReadinessCollectionDecodeFailed() => ErrorInfo(
    id: ErrorIds.dataReadinessCollectionDecodeFailed,
    tag: "app.data-readiness.collection-decode-failed",
    attributes: {},
  );

  static ErrorInfo platformAccountInvalidCredentials() => ErrorInfo(
    id: ErrorIds.platformAccountInvalidCredentials,
    tag: "platform.account.invalid-credentials",
    attributes: {},
  );

  static ErrorInfo platformAccountRateLimited({
    required int retryAfterSeconds,
  }) => ErrorInfo(
    id: ErrorIds.platformAccountRateLimited,
    tag: "platform.account.rate-limited",
    attributes: {"retry_after_seconds": retryAfterSeconds},
  );

  static ErrorInfo platformAccountBadRequest() => ErrorInfo(
    id: ErrorIds.platformAccountBadRequest,
    tag: "platform.account.bad-request",
    attributes: {},
  );

  static ErrorInfo platformAccountEmailTaken() => ErrorInfo(
    id: ErrorIds.platformAccountEmailTaken,
    tag: "platform.account.email-taken",
    attributes: {},
  );

  static ErrorInfo platformAccountAlreadyVerified() => ErrorInfo(
    id: ErrorIds.platformAccountAlreadyVerified,
    tag: "platform.account.already-verified",
    attributes: {},
  );

  static ErrorInfo platformAccountEmailUnverified() => ErrorInfo(
    id: ErrorIds.platformAccountEmailUnverified,
    tag: "platform.account.email-unverified",
    attributes: {},
  );

  static ErrorInfo platformAccountOtpInvalid() => ErrorInfo(
    id: ErrorIds.platformAccountOtpInvalid,
    tag: "platform.account.otp-invalid",
    attributes: {},
  );

  static ErrorInfo platformAccountOtpExpired() => ErrorInfo(
    id: ErrorIds.platformAccountOtpExpired,
    tag: "platform.account.otp-expired",
    attributes: {},
  );

  static ErrorInfo platformAccountRefreshTokenInvalid() => ErrorInfo(
    id: ErrorIds.platformAccountRefreshTokenInvalid,
    tag: "platform.account.invalid-token",
    attributes: {},
  );

  static ErrorInfo platformAccountAccessTokenInvalid() => ErrorInfo(
    id: ErrorIds.platformAccountAccessTokenInvalid,
    tag: "platform.account.invalid-token",
    attributes: {},
  );

  static ErrorInfo platformAccountAccessTokenStale() => ErrorInfo(
    id: ErrorIds.platformAccountAccessTokenStale,
    tag: "platform.account.invalid-token",
    attributes: {},
  );

  static ErrorInfo platformAccountDeregisterInvalidCredentials() => ErrorInfo(
    id: ErrorIds.platformAccountDeregisterInvalidCredentials,
    tag: "platform.account.invalid-credentials",
    attributes: {},
  );

  static ErrorInfo platformAccountPermissionDenied({required String action}) =>
      ErrorInfo(
        id: ErrorIds.platformAccountPermissionDenied,
        tag: "platform.account.permission-denied",
        attributes: {"action": action},
      );

  static ErrorInfo platformPublicBadRequest() => ErrorInfo(
    id: ErrorIds.platformPublicBadRequest,
    tag: "platform.public.bad-request",
    attributes: {},
  );

  static ErrorInfo platformPublicNotFound({required String resource}) =>
      ErrorInfo(
        id: ErrorIds.platformPublicNotFound,
        tag: "platform.public.not-found",
        attributes: {"resource": resource},
      );

  static ErrorInfo platformPublicForbidden({required String action}) =>
      ErrorInfo(
        id: ErrorIds.platformPublicForbidden,
        tag: "platform.public.forbidden",
        attributes: {"action": action},
      );

  static ErrorInfo platformPublicFitStorageRequestFailed() => ErrorInfo(
    id: ErrorIds.platformPublicFitStorageRequestFailed,
    tag: "platform.public.fit-storage-request-failed",
    attributes: {},
  );

  static ErrorInfo platformFitStorageMalformedRequest() => ErrorInfo(
    id: ErrorIds.platformFitStorageMalformedRequest,
    tag: "platform.fit-storage.bad-request",
    attributes: {},
  );

  static ErrorInfo platformFitStorageInvalidFitStructure() => ErrorInfo(
    id: ErrorIds.platformFitStorageInvalidFitStructure,
    tag: "platform.fit-storage.bad-request",
    attributes: {},
  );

  static ErrorInfo platformFitStorageInvalidSnapshotHash() => ErrorInfo(
    id: ErrorIds.platformFitStorageInvalidSnapshotHash,
    tag: "platform.fit-storage.bad-request",
    attributes: {},
  );

  static ErrorInfo platformFitStorageSnapshotIncomplete({
    required String serverId,
    required String snapshotHash,
    String? latestSnapshotHash,
  }) => ErrorInfo(
    id: ErrorIds.platformFitStorageSnapshotIncomplete,
    tag: "platform.fit-storage.snapshot-incomplete",
    attributes: {
      "server_id": serverId,
      "snapshot_hash": snapshotHash,
      if (latestSnapshotHash != null)
        "latest_snapshot_hash": latestSnapshotHash,
    },
  );

  static ErrorInfo platformFitStorageUnknownType({required int typeId}) =>
      ErrorInfo(
        id: ErrorIds.platformFitStorageUnknownType,
        tag: "platform.fit-storage.unknown-type",
        attributes: {"type_id": typeId},
      );

  static ErrorInfo platformFitStorageValidationFailed({
    required int issueCount,
  }) => ErrorInfo(
    id: ErrorIds.platformFitStorageValidationFailed,
    tag: "platform.fit-storage.validation-failed",
    attributes: {"issue_count": issueCount},
  );

  static ErrorInfo platformFitStorageFitNotFound({required String fitHash}) =>
      ErrorInfo(
        id: ErrorIds.platformFitStorageFitNotFound,
        tag: "platform.fit-storage.not-found",
        attributes: {"fit_hash": fitHash},
      );

  static ErrorInfo platformFitStorageRouteNotFound() => ErrorInfo(
    id: ErrorIds.platformFitStorageRouteNotFound,
    tag: "platform.fit-storage.not-found",
    attributes: {},
  );

  static ErrorInfo issueRedirectInvalidJson() => ErrorInfo(
    id: ErrorIds.issueRedirectInvalidJson,
    tag: "issue.redirect.invalid-json",
    attributes: {},
  );

  static ErrorInfo issueRedirectValidationFailed() => ErrorInfo(
    id: ErrorIds.issueRedirectValidationFailed,
    tag: "issue.redirect.validation-failed",
    attributes: {},
  );

  static ErrorInfo issueRedirectMisconfigured() => ErrorInfo(
    id: ErrorIds.issueRedirectMisconfigured,
    tag: "issue.redirect.misconfigured",
    attributes: {},
  );

  static ErrorInfo dataSyncAuthUnauthorized() => ErrorInfo(
    id: ErrorIds.dataSyncAuthUnauthorized,
    tag: "data-sync.auth.unauthorized",
    attributes: {},
  );

  static ErrorInfo dataSyncUpgradeRequired() => ErrorInfo(
    id: ErrorIds.dataSyncUpgradeRequired,
    tag: "data-sync.upgrade-required",
    attributes: {},
  );

  static ErrorInfo dataSyncSnapshotInvalidSelector() => ErrorInfo(
    id: ErrorIds.dataSyncSnapshotInvalidSelector,
    tag: "data-sync.snapshot.invalid-selector",
    attributes: {},
  );

  static ErrorInfo dataSyncFrameInvalidJson() => ErrorInfo(
    id: ErrorIds.dataSyncFrameInvalidJson,
    tag: "data-sync.frame.invalid-json",
    attributes: {},
  );

  static ErrorInfo dataSyncFrameValidationFailed() => ErrorInfo(
    id: ErrorIds.dataSyncFrameValidationFailed,
    tag: "data-sync.frame.validation-failed",
    attributes: {},
  );

  static ErrorInfo dataSyncContentInvalidBase64({
    required String family,
    required String contentHash,
  }) => ErrorInfo(
    id: ErrorIds.dataSyncContentInvalidBase64,
    tag: "data-sync.content.invalid-base64",
    attributes: {"family": family, "content_hash": contentHash},
  );

  static ErrorInfo dataSyncContentHashMismatch({
    required String family,
    required String contentHash,
  }) => ErrorInfo(
    id: ErrorIds.dataSyncContentHashMismatch,
    tag: "data-sync.content.hash-mismatch",
    attributes: {"family": family, "content_hash": contentHash},
  );

  static ErrorInfo dataSyncContentMalformedIndex({
    required String family,
    required String contentHash,
  }) => ErrorInfo(
    id: ErrorIds.dataSyncContentMalformedIndex,
    tag: "data-sync.content.malformed-index",
    attributes: {"family": family, "content_hash": contentHash},
  );

  static ErrorInfo dataSyncContentMetadataMismatch({
    required String family,
    required String contentHash,
  }) => ErrorInfo(
    id: ErrorIds.dataSyncContentMetadataMismatch,
    tag: "data-sync.content.metadata-mismatch",
    attributes: {"family": family, "content_hash": contentHash},
  );

  static ErrorInfo dataSyncSnapshotAlreadyComplete({
    required String serverId,
    required String snapshotHash,
  }) => ErrorInfo(
    id: ErrorIds.dataSyncSnapshotAlreadyComplete,
    tag: "data-sync.snapshot.already-complete",
    attributes: {"server_id": serverId, "snapshot_hash": snapshotHash},
  );

  static ErrorInfo dataSyncRegisterDuplicateLinks({
    required String serverId,
    required String snapshotHash,
  }) => ErrorInfo(
    id: ErrorIds.dataSyncRegisterDuplicateLinks,
    tag: "data-sync.register.duplicate-links",
    attributes: {"server_id": serverId, "snapshot_hash": snapshotHash},
  );

  static ErrorInfo dataSyncRegisterUnknownBlobs({
    required String serverId,
    required String snapshotHash,
  }) => ErrorInfo(
    id: ErrorIds.dataSyncRegisterUnknownBlobs,
    tag: "data-sync.register.unknown-blobs",
    attributes: {"server_id": serverId, "snapshot_hash": snapshotHash},
  );

  static ErrorInfo dataSyncSnapshotIncomplete({
    required String serverId,
    required String snapshotHash,
    required int expected,
    required int registered,
  }) => ErrorInfo(
    id: ErrorIds.dataSyncSnapshotIncomplete,
    tag: "data-sync.snapshot.incomplete",
    attributes: {
      "server_id": serverId,
      "snapshot_hash": snapshotHash,
      "expected": expected,
      "registered": registered,
    },
  );

  static ErrorInfo releaseMisconfigured() => ErrorInfo(
    id: ErrorIds.releaseMisconfigured,
    tag: "release.misconfigured",
    attributes: {},
  );

  static ErrorInfo releaseRegistryNotFound() => ErrorInfo(
    id: ErrorIds.releaseRegistryNotFound,
    tag: "release.registry.not-found",
    attributes: {},
  );

  static ErrorInfo releaseChannelUnavailable() => ErrorInfo(
    id: ErrorIds.releaseChannelUnavailable,
    tag: "release.channel.unavailable",
    attributes: {},
  );

  static ErrorInfo releaseChannelNotFound({required String channel}) =>
      ErrorInfo(
        id: ErrorIds.releaseChannelNotFound,
        tag: "release.channel.not-found",
        attributes: {"channel": channel},
      );

  static ErrorInfo releaseVariantNotFound({
    required String channel,
    required String variant,
  }) => ErrorInfo(
    id: ErrorIds.releaseVariantNotFound,
    tag: "release.variant.not-found",
    attributes: {"channel": channel, "variant": variant},
  );

  static ErrorInfo releaseStaleContentHash({
    required String channel,
    required String variant,
  }) => ErrorInfo(
    id: ErrorIds.releaseStaleContentHash,
    tag: "release.content-hash.stale",
    attributes: {"channel": channel, "variant": variant},
  );

  static ErrorInfo releaseBlobNotFound() => ErrorInfo(
    id: ErrorIds.releaseBlobNotFound,
    tag: "release.blob.not-found",
    attributes: {},
  );

  static ErrorInfo emailFilterSubjectPrefix({required String requiredPrefix}) =>
      ErrorInfo(
        id: ErrorIds.emailFilterSubjectPrefix,
        tag: "email.filter.subject-prefix",
        attributes: {"required_prefix": requiredPrefix},
      );
}
