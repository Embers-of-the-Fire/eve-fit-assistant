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
        title: "不支持的配装格式",
        short: "文本不是受支持的配装格式。请粘贴 EFA 或 EFT 配装后重试。",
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
          "zh": "导入配装中无法解析的物品名称。",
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
        short: "配装包含未知物品：{type_name}。请更新游戏数据后重试。",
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
  static const int nativeEngineInitializationFailed = 20001;
  static const int platformAccountInvalidCredentials = 30001;
  static const int platformAccountRateLimited = 30002;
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

  static ErrorInfo nativeEngineInitializationFailed({required String source}) =>
      ErrorInfo(
        id: ErrorIds.nativeEngineInitializationFailed,
        tag: "native.engine.initialization-failed",
        attributes: {"source": source},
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
}
