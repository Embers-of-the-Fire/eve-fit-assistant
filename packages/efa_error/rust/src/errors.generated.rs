// GENERATED CODE - DO NOT EDIT BY HAND. Regenerate with `./x generate errors`.

use crate::runtime::{ErrorDefinition, ErrorSeverity};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
#[repr(u32)]
pub enum ErrorId {
    Unexpected = 1000,
    NetworkUnavailable = 1001,
    FitImportFormatError = 12001,
    FitImportUnknownType = 12002,
    FitImportEmptyInput = 12003,
    FitImportFittingLinkUnsupported = 12004,
    FitImportEfaVersionUnsupported = 12005,
    FitImportEfaPayloadInvalid = 12006,
    FitImportEftInvalid = 12007,
    FitImportShipUnavailable = 12008,
    FitImportDataUnavailable = 12009,
    FitImportKillmailEmptyInput = 12010,
    FitImportKillmailInvalidUrl = 12011,
    FitImportKillmailNotFound = 12012,
    FitImportKillmailFetchBlocked = 12013,
    FitImportKillmailFetchFailed = 12014,
    FitImportKillmailInvalidJson = 12015,
    FitImportKillmailUpstreamInvalid = 12016,
    FitImportKillmailShipUnavailable = 12017,
    FitImportKillmailDataUnavailable = 12018,
    FitLinkInvalid = 12019,
    FitLinkNotFound = 12020,
    FitLinkPayloadInvalid = 12021,
    FitLinkVersionUnsupported = 12022,
    FitUploadDataNotReady = 12101,
    FitShareLoadFailed = 12102,
    NativeEngineInitializationFailed = 20001,
    ChatModelListingFailed = 20002,
    ChatModelListingConfigInvalid = 20003,
    ChatSessionConfigInvalid = 20004,
    ChatCompletionFailed = 20005,
    ChatStreamFailed = 20006,
    CatalogNotFound = 21001,
    CatalogHttpError = 21002,
    CatalogSchemaError = 21003,
    ResourceIndexUnsupported = 21004,
    ResourceIndexLegacy = 21005,
    ProvisioningCheckoutFailed = 21006,
    GenerationNavigationSchema = 21007,
    WelcomeProvisioningCheckoutFailed = 21008,
    ProvisioningBlobsIncomplete = 21009,
    WelcomeProvisioningIncomplete = 21010,
    ProvisioningIndexInvalid = 21011,
    WelcomeProvisioningIndexInvalid = 21012,
    ChannelCatalogInvalid = 22001,
    ChannelCatalogMissing = 22002,
    ChannelCatalogWriteFailed = 22003,
    CheckoutNotFound = 22010,
    CheckoutServerUnavailable = 22011,
    CheckoutHistoryUnavailable = 22012,
    CheckoutUpdateDataUnavailable = 22013,
    CheckoutUpdateDownloadFailed = 22014,
    CheckoutResourceIndexInvalid = 22015,
    RepositoryRegistryCorrupt = 22016,
    RepositoryInitializationFailed = 22017,
    ReleaseIndexInvalid = 22018,
    RepositorySchemaWriteFailed = 22019,
    RepositoryClearFailed = 22020,
    RepositoryMigrationFailed = 22021,
    AppUpdateNoArtifact = 23001,
    AppUpdateNoAndroidApk = 23002,
    AppUpdateDownloadFailed = 23003,
    AppUpdateDownloadIncomplete = 23004,
    AppUpdateDownloadStorage = 23005,
    AppUpdateVerificationFailed = 23006,
    AppUpdateArtifactMissing = 23007,
    AppUpdateInstallPermission = 23008,
    AppUpdateOpenSettingsFailed = 23009,
    AppUpdateInstallFailed = 23010,
    AppUpdateCheckFailed = 23011,
    AppUpdateVersionInvalid = 23012,
    AppUpdateOpenLinkFailed = 23013,
    AppUpdateCopyLinkFailed = 23014,
    AppUpdateVerificationReadFailed = 23015,
    StorageRootConflict = 24001,
    StorageRootMoveFailed = 24002,
    StorageRootPreferenceFailed = 24003,
    DescriptionLinkFailed = 24006,
    DescriptionItemFailed = 24007,
    StorageResetFailed = 24008,
    CharacterLoadFailed = 24021,
    CharacterSaveFailed = 24022,
    CharacterCreateFailed = 24023,
    CharacterCloneFailed = 24024,
    CharacterDeleteFailed = 24025,
    ReportResponseInvalid = 24026,
    ReportOpenLinkFailed = 24027,
    ReportCopyContactFailed = 24028,
    ManualFeedbackDocumentMissing = 24029,
    LocaleDbDownloadUnavailable = 24121,
    LocaleDbDownloadIntegrity = 24122,
    AgentDbDownloadUnavailable = 24123,
    AgentDbDownloadIntegrity = 24124,
    AnnouncementBodyLoadFailed = 24125,
    DataReadinessCollectionDecodeFailed = 24126,
    PlatformAccountInvalidCredentials = 30001,
    PlatformAccountRateLimited = 30002,
    PlatformAccountBadRequest = 30003,
    PlatformAccountEmailTaken = 30004,
    PlatformAccountAlreadyVerified = 30005,
    PlatformAccountEmailUnverified = 30006,
    PlatformAccountOtpInvalid = 30007,
    PlatformAccountOtpExpired = 30008,
    PlatformAccountRefreshTokenInvalid = 30009,
    PlatformAccountAccessTokenInvalid = 30010,
    PlatformAccountAccessTokenStale = 30011,
    PlatformAccountDeregisterInvalidCredentials = 30012,
    PlatformAccountPermissionDenied = 30013,
    PlatformPublicBadRequest = 31001,
    PlatformPublicNotFound = 31002,
    PlatformPublicForbidden = 31003,
    PlatformPublicFitStorageRequestFailed = 31004,
    PlatformFitStorageMalformedRequest = 32001,
    PlatformFitStorageInvalidFitStructure = 32002,
    PlatformFitStorageInvalidSnapshotHash = 32003,
    PlatformFitStorageSnapshotIncomplete = 32004,
    PlatformFitStorageUnknownType = 32005,
    PlatformFitStorageValidationFailed = 32006,
    PlatformFitStorageFitNotFound = 32007,
    PlatformFitStorageRouteNotFound = 32008,
    IssueRedirectInvalidJson = 33001,
    IssueRedirectValidationFailed = 33002,
    IssueRedirectMisconfigured = 33003,
    DataSyncAuthUnauthorized = 34001,
    DataSyncUpgradeRequired = 34002,
    DataSyncSnapshotInvalidSelector = 34003,
    DataSyncFrameInvalidJson = 34004,
    DataSyncFrameValidationFailed = 34005,
    DataSyncContentInvalidBase64 = 34006,
    DataSyncContentHashMismatch = 34007,
    DataSyncContentMalformedIndex = 34008,
    DataSyncContentMetadataMismatch = 34009,
    DataSyncSnapshotAlreadyComplete = 34010,
    DataSyncRegisterDuplicateLinks = 34011,
    DataSyncRegisterUnknownBlobs = 34012,
    DataSyncSnapshotIncomplete = 34013,
    ReleaseMisconfigured = 35001,
    ReleaseRegistryNotFound = 35002,
    ReleaseChannelUnavailable = 35003,
    ReleaseChannelNotFound = 35004,
    ReleaseVariantNotFound = 35005,
    ReleaseStaleContentHash = 35006,
    ReleaseBlobNotFound = 35007,
    EmailFilterSubjectPrefix = 36001,
}

impl ErrorId {
    pub const UNEXPECTED: u32 = 1000;
    pub const NETWORK_UNAVAILABLE: u32 = 1001;
    pub const FIT_IMPORT_FORMAT_ERROR: u32 = 12001;
    pub const FIT_IMPORT_UNKNOWN_TYPE: u32 = 12002;
    pub const FIT_IMPORT_EMPTY_INPUT: u32 = 12003;
    pub const FIT_IMPORT_FITTING_LINK_UNSUPPORTED: u32 = 12004;
    pub const FIT_IMPORT_EFA_VERSION_UNSUPPORTED: u32 = 12005;
    pub const FIT_IMPORT_EFA_PAYLOAD_INVALID: u32 = 12006;
    pub const FIT_IMPORT_EFT_INVALID: u32 = 12007;
    pub const FIT_IMPORT_SHIP_UNAVAILABLE: u32 = 12008;
    pub const FIT_IMPORT_DATA_UNAVAILABLE: u32 = 12009;
    pub const FIT_IMPORT_KILLMAIL_EMPTY_INPUT: u32 = 12010;
    pub const FIT_IMPORT_KILLMAIL_INVALID_URL: u32 = 12011;
    pub const FIT_IMPORT_KILLMAIL_NOT_FOUND: u32 = 12012;
    pub const FIT_IMPORT_KILLMAIL_FETCH_BLOCKED: u32 = 12013;
    pub const FIT_IMPORT_KILLMAIL_FETCH_FAILED: u32 = 12014;
    pub const FIT_IMPORT_KILLMAIL_INVALID_JSON: u32 = 12015;
    pub const FIT_IMPORT_KILLMAIL_UPSTREAM_INVALID: u32 = 12016;
    pub const FIT_IMPORT_KILLMAIL_SHIP_UNAVAILABLE: u32 = 12017;
    pub const FIT_IMPORT_KILLMAIL_DATA_UNAVAILABLE: u32 = 12018;
    pub const FIT_LINK_INVALID: u32 = 12019;
    pub const FIT_LINK_NOT_FOUND: u32 = 12020;
    pub const FIT_LINK_PAYLOAD_INVALID: u32 = 12021;
    pub const FIT_LINK_VERSION_UNSUPPORTED: u32 = 12022;
    pub const FIT_UPLOAD_DATA_NOT_READY: u32 = 12101;
    pub const FIT_SHARE_LOAD_FAILED: u32 = 12102;
    pub const NATIVE_ENGINE_INITIALIZATION_FAILED: u32 = 20001;
    pub const CHAT_MODEL_LISTING_FAILED: u32 = 20002;
    pub const CHAT_MODEL_LISTING_CONFIG_INVALID: u32 = 20003;
    pub const CHAT_SESSION_CONFIG_INVALID: u32 = 20004;
    pub const CHAT_COMPLETION_FAILED: u32 = 20005;
    pub const CHAT_STREAM_FAILED: u32 = 20006;
    pub const CATALOG_NOT_FOUND: u32 = 21001;
    pub const CATALOG_HTTP_ERROR: u32 = 21002;
    pub const CATALOG_SCHEMA_ERROR: u32 = 21003;
    pub const RESOURCE_INDEX_UNSUPPORTED: u32 = 21004;
    pub const RESOURCE_INDEX_LEGACY: u32 = 21005;
    pub const PROVISIONING_CHECKOUT_FAILED: u32 = 21006;
    pub const GENERATION_NAVIGATION_SCHEMA: u32 = 21007;
    pub const WELCOME_PROVISIONING_CHECKOUT_FAILED: u32 = 21008;
    pub const PROVISIONING_BLOBS_INCOMPLETE: u32 = 21009;
    pub const WELCOME_PROVISIONING_INCOMPLETE: u32 = 21010;
    pub const PROVISIONING_INDEX_INVALID: u32 = 21011;
    pub const WELCOME_PROVISIONING_INDEX_INVALID: u32 = 21012;
    pub const CHANNEL_CATALOG_INVALID: u32 = 22001;
    pub const CHANNEL_CATALOG_MISSING: u32 = 22002;
    pub const CHANNEL_CATALOG_WRITE_FAILED: u32 = 22003;
    pub const CHECKOUT_NOT_FOUND: u32 = 22010;
    pub const CHECKOUT_SERVER_UNAVAILABLE: u32 = 22011;
    pub const CHECKOUT_HISTORY_UNAVAILABLE: u32 = 22012;
    pub const CHECKOUT_UPDATE_DATA_UNAVAILABLE: u32 = 22013;
    pub const CHECKOUT_UPDATE_DOWNLOAD_FAILED: u32 = 22014;
    pub const CHECKOUT_RESOURCE_INDEX_INVALID: u32 = 22015;
    pub const REPOSITORY_REGISTRY_CORRUPT: u32 = 22016;
    pub const REPOSITORY_INITIALIZATION_FAILED: u32 = 22017;
    pub const RELEASE_INDEX_INVALID: u32 = 22018;
    pub const REPOSITORY_SCHEMA_WRITE_FAILED: u32 = 22019;
    pub const REPOSITORY_CLEAR_FAILED: u32 = 22020;
    pub const REPOSITORY_MIGRATION_FAILED: u32 = 22021;
    pub const APP_UPDATE_NO_ARTIFACT: u32 = 23001;
    pub const APP_UPDATE_NO_ANDROID_APK: u32 = 23002;
    pub const APP_UPDATE_DOWNLOAD_FAILED: u32 = 23003;
    pub const APP_UPDATE_DOWNLOAD_INCOMPLETE: u32 = 23004;
    pub const APP_UPDATE_DOWNLOAD_STORAGE: u32 = 23005;
    pub const APP_UPDATE_VERIFICATION_FAILED: u32 = 23006;
    pub const APP_UPDATE_ARTIFACT_MISSING: u32 = 23007;
    pub const APP_UPDATE_INSTALL_PERMISSION: u32 = 23008;
    pub const APP_UPDATE_OPEN_SETTINGS_FAILED: u32 = 23009;
    pub const APP_UPDATE_INSTALL_FAILED: u32 = 23010;
    pub const APP_UPDATE_CHECK_FAILED: u32 = 23011;
    pub const APP_UPDATE_VERSION_INVALID: u32 = 23012;
    pub const APP_UPDATE_OPEN_LINK_FAILED: u32 = 23013;
    pub const APP_UPDATE_COPY_LINK_FAILED: u32 = 23014;
    pub const APP_UPDATE_VERIFICATION_READ_FAILED: u32 = 23015;
    pub const STORAGE_ROOT_CONFLICT: u32 = 24001;
    pub const STORAGE_ROOT_MOVE_FAILED: u32 = 24002;
    pub const STORAGE_ROOT_PREFERENCE_FAILED: u32 = 24003;
    pub const DESCRIPTION_LINK_FAILED: u32 = 24006;
    pub const DESCRIPTION_ITEM_FAILED: u32 = 24007;
    pub const STORAGE_RESET_FAILED: u32 = 24008;
    pub const CHARACTER_LOAD_FAILED: u32 = 24021;
    pub const CHARACTER_SAVE_FAILED: u32 = 24022;
    pub const CHARACTER_CREATE_FAILED: u32 = 24023;
    pub const CHARACTER_CLONE_FAILED: u32 = 24024;
    pub const CHARACTER_DELETE_FAILED: u32 = 24025;
    pub const REPORT_RESPONSE_INVALID: u32 = 24026;
    pub const REPORT_OPEN_LINK_FAILED: u32 = 24027;
    pub const REPORT_COPY_CONTACT_FAILED: u32 = 24028;
    pub const MANUAL_FEEDBACK_DOCUMENT_MISSING: u32 = 24029;
    pub const LOCALE_DB_DOWNLOAD_UNAVAILABLE: u32 = 24121;
    pub const LOCALE_DB_DOWNLOAD_INTEGRITY: u32 = 24122;
    pub const AGENT_DB_DOWNLOAD_UNAVAILABLE: u32 = 24123;
    pub const AGENT_DB_DOWNLOAD_INTEGRITY: u32 = 24124;
    pub const ANNOUNCEMENT_BODY_LOAD_FAILED: u32 = 24125;
    pub const DATA_READINESS_COLLECTION_DECODE_FAILED: u32 = 24126;
    pub const PLATFORM_ACCOUNT_INVALID_CREDENTIALS: u32 = 30001;
    pub const PLATFORM_ACCOUNT_RATE_LIMITED: u32 = 30002;
    pub const PLATFORM_ACCOUNT_BAD_REQUEST: u32 = 30003;
    pub const PLATFORM_ACCOUNT_EMAIL_TAKEN: u32 = 30004;
    pub const PLATFORM_ACCOUNT_ALREADY_VERIFIED: u32 = 30005;
    pub const PLATFORM_ACCOUNT_EMAIL_UNVERIFIED: u32 = 30006;
    pub const PLATFORM_ACCOUNT_OTP_INVALID: u32 = 30007;
    pub const PLATFORM_ACCOUNT_OTP_EXPIRED: u32 = 30008;
    pub const PLATFORM_ACCOUNT_REFRESH_TOKEN_INVALID: u32 = 30009;
    pub const PLATFORM_ACCOUNT_ACCESS_TOKEN_INVALID: u32 = 30010;
    pub const PLATFORM_ACCOUNT_ACCESS_TOKEN_STALE: u32 = 30011;
    pub const PLATFORM_ACCOUNT_DEREGISTER_INVALID_CREDENTIALS: u32 = 30012;
    pub const PLATFORM_ACCOUNT_PERMISSION_DENIED: u32 = 30013;
    pub const PLATFORM_PUBLIC_BAD_REQUEST: u32 = 31001;
    pub const PLATFORM_PUBLIC_NOT_FOUND: u32 = 31002;
    pub const PLATFORM_PUBLIC_FORBIDDEN: u32 = 31003;
    pub const PLATFORM_PUBLIC_FIT_STORAGE_REQUEST_FAILED: u32 = 31004;
    pub const PLATFORM_FIT_STORAGE_MALFORMED_REQUEST: u32 = 32001;
    pub const PLATFORM_FIT_STORAGE_INVALID_FIT_STRUCTURE: u32 = 32002;
    pub const PLATFORM_FIT_STORAGE_INVALID_SNAPSHOT_HASH: u32 = 32003;
    pub const PLATFORM_FIT_STORAGE_SNAPSHOT_INCOMPLETE: u32 = 32004;
    pub const PLATFORM_FIT_STORAGE_UNKNOWN_TYPE: u32 = 32005;
    pub const PLATFORM_FIT_STORAGE_VALIDATION_FAILED: u32 = 32006;
    pub const PLATFORM_FIT_STORAGE_FIT_NOT_FOUND: u32 = 32007;
    pub const PLATFORM_FIT_STORAGE_ROUTE_NOT_FOUND: u32 = 32008;
    pub const ISSUE_REDIRECT_INVALID_JSON: u32 = 33001;
    pub const ISSUE_REDIRECT_VALIDATION_FAILED: u32 = 33002;
    pub const ISSUE_REDIRECT_MISCONFIGURED: u32 = 33003;
    pub const DATA_SYNC_AUTH_UNAUTHORIZED: u32 = 34001;
    pub const DATA_SYNC_UPGRADE_REQUIRED: u32 = 34002;
    pub const DATA_SYNC_SNAPSHOT_INVALID_SELECTOR: u32 = 34003;
    pub const DATA_SYNC_FRAME_INVALID_JSON: u32 = 34004;
    pub const DATA_SYNC_FRAME_VALIDATION_FAILED: u32 = 34005;
    pub const DATA_SYNC_CONTENT_INVALID_BASE64: u32 = 34006;
    pub const DATA_SYNC_CONTENT_HASH_MISMATCH: u32 = 34007;
    pub const DATA_SYNC_CONTENT_MALFORMED_INDEX: u32 = 34008;
    pub const DATA_SYNC_CONTENT_METADATA_MISMATCH: u32 = 34009;
    pub const DATA_SYNC_SNAPSHOT_ALREADY_COMPLETE: u32 = 34010;
    pub const DATA_SYNC_REGISTER_DUPLICATE_LINKS: u32 = 34011;
    pub const DATA_SYNC_REGISTER_UNKNOWN_BLOBS: u32 = 34012;
    pub const DATA_SYNC_SNAPSHOT_INCOMPLETE: u32 = 34013;
    pub const RELEASE_MISCONFIGURED: u32 = 35001;
    pub const RELEASE_REGISTRY_NOT_FOUND: u32 = 35002;
    pub const RELEASE_CHANNEL_UNAVAILABLE: u32 = 35003;
    pub const RELEASE_CHANNEL_NOT_FOUND: u32 = 35004;
    pub const RELEASE_VARIANT_NOT_FOUND: u32 = 35005;
    pub const RELEASE_STALE_CONTENT_HASH: u32 = 35006;
    pub const RELEASE_BLOB_NOT_FOUND: u32 = 35007;
    pub const EMAIL_FILTER_SUBJECT_PREFIX: u32 = 36001;
}

impl TryFrom<u32> for ErrorId {
    type Error = u32;

    fn try_from(value: u32) -> Result<Self, Self::Error> {
        match value {
            1000 => Ok(Self::Unexpected),
            1001 => Ok(Self::NetworkUnavailable),
            12001 => Ok(Self::FitImportFormatError),
            12002 => Ok(Self::FitImportUnknownType),
            12003 => Ok(Self::FitImportEmptyInput),
            12004 => Ok(Self::FitImportFittingLinkUnsupported),
            12005 => Ok(Self::FitImportEfaVersionUnsupported),
            12006 => Ok(Self::FitImportEfaPayloadInvalid),
            12007 => Ok(Self::FitImportEftInvalid),
            12008 => Ok(Self::FitImportShipUnavailable),
            12009 => Ok(Self::FitImportDataUnavailable),
            12010 => Ok(Self::FitImportKillmailEmptyInput),
            12011 => Ok(Self::FitImportKillmailInvalidUrl),
            12012 => Ok(Self::FitImportKillmailNotFound),
            12013 => Ok(Self::FitImportKillmailFetchBlocked),
            12014 => Ok(Self::FitImportKillmailFetchFailed),
            12015 => Ok(Self::FitImportKillmailInvalidJson),
            12016 => Ok(Self::FitImportKillmailUpstreamInvalid),
            12017 => Ok(Self::FitImportKillmailShipUnavailable),
            12018 => Ok(Self::FitImportKillmailDataUnavailable),
            12019 => Ok(Self::FitLinkInvalid),
            12020 => Ok(Self::FitLinkNotFound),
            12021 => Ok(Self::FitLinkPayloadInvalid),
            12022 => Ok(Self::FitLinkVersionUnsupported),
            12101 => Ok(Self::FitUploadDataNotReady),
            12102 => Ok(Self::FitShareLoadFailed),
            20001 => Ok(Self::NativeEngineInitializationFailed),
            20002 => Ok(Self::ChatModelListingFailed),
            20003 => Ok(Self::ChatModelListingConfigInvalid),
            20004 => Ok(Self::ChatSessionConfigInvalid),
            20005 => Ok(Self::ChatCompletionFailed),
            20006 => Ok(Self::ChatStreamFailed),
            21001 => Ok(Self::CatalogNotFound),
            21002 => Ok(Self::CatalogHttpError),
            21003 => Ok(Self::CatalogSchemaError),
            21004 => Ok(Self::ResourceIndexUnsupported),
            21005 => Ok(Self::ResourceIndexLegacy),
            21006 => Ok(Self::ProvisioningCheckoutFailed),
            21007 => Ok(Self::GenerationNavigationSchema),
            21008 => Ok(Self::WelcomeProvisioningCheckoutFailed),
            21009 => Ok(Self::ProvisioningBlobsIncomplete),
            21010 => Ok(Self::WelcomeProvisioningIncomplete),
            21011 => Ok(Self::ProvisioningIndexInvalid),
            21012 => Ok(Self::WelcomeProvisioningIndexInvalid),
            22001 => Ok(Self::ChannelCatalogInvalid),
            22002 => Ok(Self::ChannelCatalogMissing),
            22003 => Ok(Self::ChannelCatalogWriteFailed),
            22010 => Ok(Self::CheckoutNotFound),
            22011 => Ok(Self::CheckoutServerUnavailable),
            22012 => Ok(Self::CheckoutHistoryUnavailable),
            22013 => Ok(Self::CheckoutUpdateDataUnavailable),
            22014 => Ok(Self::CheckoutUpdateDownloadFailed),
            22015 => Ok(Self::CheckoutResourceIndexInvalid),
            22016 => Ok(Self::RepositoryRegistryCorrupt),
            22017 => Ok(Self::RepositoryInitializationFailed),
            22018 => Ok(Self::ReleaseIndexInvalid),
            22019 => Ok(Self::RepositorySchemaWriteFailed),
            22020 => Ok(Self::RepositoryClearFailed),
            22021 => Ok(Self::RepositoryMigrationFailed),
            23001 => Ok(Self::AppUpdateNoArtifact),
            23002 => Ok(Self::AppUpdateNoAndroidApk),
            23003 => Ok(Self::AppUpdateDownloadFailed),
            23004 => Ok(Self::AppUpdateDownloadIncomplete),
            23005 => Ok(Self::AppUpdateDownloadStorage),
            23006 => Ok(Self::AppUpdateVerificationFailed),
            23007 => Ok(Self::AppUpdateArtifactMissing),
            23008 => Ok(Self::AppUpdateInstallPermission),
            23009 => Ok(Self::AppUpdateOpenSettingsFailed),
            23010 => Ok(Self::AppUpdateInstallFailed),
            23011 => Ok(Self::AppUpdateCheckFailed),
            23012 => Ok(Self::AppUpdateVersionInvalid),
            23013 => Ok(Self::AppUpdateOpenLinkFailed),
            23014 => Ok(Self::AppUpdateCopyLinkFailed),
            23015 => Ok(Self::AppUpdateVerificationReadFailed),
            24001 => Ok(Self::StorageRootConflict),
            24002 => Ok(Self::StorageRootMoveFailed),
            24003 => Ok(Self::StorageRootPreferenceFailed),
            24006 => Ok(Self::DescriptionLinkFailed),
            24007 => Ok(Self::DescriptionItemFailed),
            24008 => Ok(Self::StorageResetFailed),
            24021 => Ok(Self::CharacterLoadFailed),
            24022 => Ok(Self::CharacterSaveFailed),
            24023 => Ok(Self::CharacterCreateFailed),
            24024 => Ok(Self::CharacterCloneFailed),
            24025 => Ok(Self::CharacterDeleteFailed),
            24026 => Ok(Self::ReportResponseInvalid),
            24027 => Ok(Self::ReportOpenLinkFailed),
            24028 => Ok(Self::ReportCopyContactFailed),
            24029 => Ok(Self::ManualFeedbackDocumentMissing),
            24121 => Ok(Self::LocaleDbDownloadUnavailable),
            24122 => Ok(Self::LocaleDbDownloadIntegrity),
            24123 => Ok(Self::AgentDbDownloadUnavailable),
            24124 => Ok(Self::AgentDbDownloadIntegrity),
            24125 => Ok(Self::AnnouncementBodyLoadFailed),
            24126 => Ok(Self::DataReadinessCollectionDecodeFailed),
            30001 => Ok(Self::PlatformAccountInvalidCredentials),
            30002 => Ok(Self::PlatformAccountRateLimited),
            30003 => Ok(Self::PlatformAccountBadRequest),
            30004 => Ok(Self::PlatformAccountEmailTaken),
            30005 => Ok(Self::PlatformAccountAlreadyVerified),
            30006 => Ok(Self::PlatformAccountEmailUnverified),
            30007 => Ok(Self::PlatformAccountOtpInvalid),
            30008 => Ok(Self::PlatformAccountOtpExpired),
            30009 => Ok(Self::PlatformAccountRefreshTokenInvalid),
            30010 => Ok(Self::PlatformAccountAccessTokenInvalid),
            30011 => Ok(Self::PlatformAccountAccessTokenStale),
            30012 => Ok(Self::PlatformAccountDeregisterInvalidCredentials),
            30013 => Ok(Self::PlatformAccountPermissionDenied),
            31001 => Ok(Self::PlatformPublicBadRequest),
            31002 => Ok(Self::PlatformPublicNotFound),
            31003 => Ok(Self::PlatformPublicForbidden),
            31004 => Ok(Self::PlatformPublicFitStorageRequestFailed),
            32001 => Ok(Self::PlatformFitStorageMalformedRequest),
            32002 => Ok(Self::PlatformFitStorageInvalidFitStructure),
            32003 => Ok(Self::PlatformFitStorageInvalidSnapshotHash),
            32004 => Ok(Self::PlatformFitStorageSnapshotIncomplete),
            32005 => Ok(Self::PlatformFitStorageUnknownType),
            32006 => Ok(Self::PlatformFitStorageValidationFailed),
            32007 => Ok(Self::PlatformFitStorageFitNotFound),
            32008 => Ok(Self::PlatformFitStorageRouteNotFound),
            33001 => Ok(Self::IssueRedirectInvalidJson),
            33002 => Ok(Self::IssueRedirectValidationFailed),
            33003 => Ok(Self::IssueRedirectMisconfigured),
            34001 => Ok(Self::DataSyncAuthUnauthorized),
            34002 => Ok(Self::DataSyncUpgradeRequired),
            34003 => Ok(Self::DataSyncSnapshotInvalidSelector),
            34004 => Ok(Self::DataSyncFrameInvalidJson),
            34005 => Ok(Self::DataSyncFrameValidationFailed),
            34006 => Ok(Self::DataSyncContentInvalidBase64),
            34007 => Ok(Self::DataSyncContentHashMismatch),
            34008 => Ok(Self::DataSyncContentMalformedIndex),
            34009 => Ok(Self::DataSyncContentMetadataMismatch),
            34010 => Ok(Self::DataSyncSnapshotAlreadyComplete),
            34011 => Ok(Self::DataSyncRegisterDuplicateLinks),
            34012 => Ok(Self::DataSyncRegisterUnknownBlobs),
            34013 => Ok(Self::DataSyncSnapshotIncomplete),
            35001 => Ok(Self::ReleaseMisconfigured),
            35002 => Ok(Self::ReleaseRegistryNotFound),
            35003 => Ok(Self::ReleaseChannelUnavailable),
            35004 => Ok(Self::ReleaseChannelNotFound),
            35005 => Ok(Self::ReleaseVariantNotFound),
            35006 => Ok(Self::ReleaseStaleContentHash),
            35007 => Ok(Self::ReleaseBlobNotFound),
            36001 => Ok(Self::EmailFilterSubjectPrefix),
            unknown => Err(unknown),
        }
    }
}

pub const ERROR_DEFINITIONS: &[ErrorDefinition] = &[
    ErrorDefinition {
        id: 1000,
        slug: "unexpected",
        tag: "common.unexpected",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 1001,
        slug: "network-unavailable",
        tag: "common.network.unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12001,
        slug: "fit-import-format-error",
        tag: "fit.import.format-error",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12002,
        slug: "fit-import-unknown-type",
        tag: "fit.import.unknown-type",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12003,
        slug: "fit-import-empty-input",
        tag: "fit.import.empty-input",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12004,
        slug: "fit-import-fitting-link-unsupported",
        tag: "fit.import.fitting-link-unsupported",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12005,
        slug: "fit-import-efa-version-unsupported",
        tag: "fit.import.efa-version-unsupported",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12006,
        slug: "fit-import-efa-payload-invalid",
        tag: "fit.import.efa-payload-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12007,
        slug: "fit-import-eft-invalid",
        tag: "fit.import.eft-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12008,
        slug: "fit-import-ship-unavailable",
        tag: "fit.import.ship-unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12009,
        slug: "fit-import-data-unavailable",
        tag: "fit.import.data-unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12010,
        slug: "fit-import-killmail-empty-input",
        tag: "fit.import.killmail.empty-input",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12011,
        slug: "fit-import-killmail-invalid-url",
        tag: "fit.import.killmail.invalid-url",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12012,
        slug: "fit-import-killmail-not-found",
        tag: "fit.import.killmail.not-found",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12013,
        slug: "fit-import-killmail-fetch-blocked",
        tag: "fit.import.killmail.fetch-blocked",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12014,
        slug: "fit-import-killmail-fetch-failed",
        tag: "fit.import.killmail.fetch-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12015,
        slug: "fit-import-killmail-invalid-json",
        tag: "fit.import.killmail.invalid-json",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12016,
        slug: "fit-import-killmail-upstream-invalid",
        tag: "fit.import.killmail.upstream-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12017,
        slug: "fit-import-killmail-ship-unavailable",
        tag: "fit.import.killmail.ship-unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12018,
        slug: "fit-import-killmail-data-unavailable",
        tag: "fit.import.killmail.data-unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12019,
        slug: "fit-link-invalid",
        tag: "fit.link.invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12020,
        slug: "fit-link-not-found",
        tag: "fit.link.not-found",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12021,
        slug: "fit-link-payload-invalid",
        tag: "fit.link.payload-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12022,
        slug: "fit-link-version-unsupported",
        tag: "fit.link.version-unsupported",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12101,
        slug: "fit-upload-data-not-ready",
        tag: "fit.upload.data-not-ready",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 12102,
        slug: "fit-share-load-failed",
        tag: "fit.share.load-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 20001,
        slug: "native-engine-initialization-failed",
        tag: "native.engine.initialization-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 20002,
        slug: "chat-model-listing-failed",
        tag: "chat.model-listing.failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 20003,
        slug: "chat-model-listing-config-invalid",
        tag: "chat.config.invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 20004,
        slug: "chat-session-config-invalid",
        tag: "chat.config.invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 20005,
        slug: "chat-completion-failed",
        tag: "chat.completion.failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 20006,
        slug: "chat-stream-failed",
        tag: "chat.stream.failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 21001,
        slug: "catalog-not-found",
        tag: "catalog.not-found",
        severity: ErrorSeverity::Error,
        http_status: Some(404),
    },
    ErrorDefinition {
        id: 21002,
        slug: "catalog-http-error",
        tag: "catalog.http-error",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 21003,
        slug: "catalog-schema-error",
        tag: "catalog.schema-error",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 21004,
        slug: "resource-index-unsupported",
        tag: "resource-index.unsupported",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 21005,
        slug: "resource-index-legacy",
        tag: "resource-index.legacy-format",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 21006,
        slug: "provisioning-checkout-failed",
        tag: "provisioning.checkout-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 21007,
        slug: "generation-navigation-schema",
        tag: "generation.navigation.schema",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 21008,
        slug: "welcome-provisioning-checkout-failed",
        tag: "welcome.provisioning.checkout-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 21009,
        slug: "provisioning-blobs-incomplete",
        tag: "provisioning.blobs-incomplete",
        severity: ErrorSeverity::Warning,
        http_status: None,
    },
    ErrorDefinition {
        id: 21010,
        slug: "welcome-provisioning-incomplete",
        tag: "welcome.provisioning.incomplete",
        severity: ErrorSeverity::Warning,
        http_status: None,
    },
    ErrorDefinition {
        id: 21011,
        slug: "provisioning-index-invalid",
        tag: "provisioning.index-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 21012,
        slug: "welcome-provisioning-index-invalid",
        tag: "welcome.provisioning.index-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22001,
        slug: "channel-catalog-invalid",
        tag: "app.storage.channel-catalog-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22002,
        slug: "channel-catalog-missing",
        tag: "app.storage.channel-catalog-missing",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22003,
        slug: "channel-catalog-write-failed",
        tag: "app.storage.channel-catalog-write-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22010,
        slug: "checkout-not-found",
        tag: "app.storage.checkout-not-found",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22011,
        slug: "checkout-server-unavailable",
        tag: "app.storage.checkout-server-unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22012,
        slug: "checkout-history-unavailable",
        tag: "app.storage.checkout-history-unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22013,
        slug: "checkout-update-data-unavailable",
        tag: "app.storage.checkout-update-data-unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22014,
        slug: "checkout-update-download-failed",
        tag: "app.storage.checkout-update-download-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22015,
        slug: "checkout-resource-index-invalid",
        tag: "app.storage.checkout-resource-index-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22016,
        slug: "repository-registry-corrupt",
        tag: "app.storage.repository-registry-corrupt",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22017,
        slug: "repository-initialization-failed",
        tag: "app.storage.repository-initialization-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22018,
        slug: "release-index-invalid",
        tag: "app.storage.release-index-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22019,
        slug: "repository-schema-write-failed",
        tag: "app.storage.repository-schema-write-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22020,
        slug: "repository-clear-failed",
        tag: "app.storage.repository-clear-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 22021,
        slug: "repository-migration-failed",
        tag: "app.storage.repository-migration-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23001,
        slug: "app-update-no-artifact",
        tag: "app.update.no-artifact",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23002,
        slug: "app-update-no-android-apk",
        tag: "app.update.no-artifact",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23003,
        slug: "app-update-download-failed",
        tag: "app.update.download-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23004,
        slug: "app-update-download-incomplete",
        tag: "app.update.download-incomplete",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23005,
        slug: "app-update-download-storage",
        tag: "app.update.download-storage",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23006,
        slug: "app-update-verification-failed",
        tag: "app.update.verification-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23007,
        slug: "app-update-artifact-missing",
        tag: "app.update.artifact-missing",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23008,
        slug: "app-update-install-permission",
        tag: "app.update.install-permission",
        severity: ErrorSeverity::Warning,
        http_status: None,
    },
    ErrorDefinition {
        id: 23009,
        slug: "app-update-open-settings-failed",
        tag: "app.update.open-settings-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23010,
        slug: "app-update-install-failed",
        tag: "app.update.install-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23011,
        slug: "app-update-check-failed",
        tag: "app.update.check-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23012,
        slug: "app-update-version-invalid",
        tag: "app.update.version-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23013,
        slug: "app-update-open-link-failed",
        tag: "app.update.open-link-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23014,
        slug: "app-update-copy-link-failed",
        tag: "app.update.copy-link-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 23015,
        slug: "app-update-verification-read-failed",
        tag: "app.update.verification-read-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24001,
        slug: "storage-root-conflict",
        tag: "app.storage.root-conflict",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24002,
        slug: "storage-root-move-failed",
        tag: "app.storage.root-move-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24003,
        slug: "storage-root-preference-failed",
        tag: "app.storage.root-preference-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24006,
        slug: "description-link-failed",
        tag: "app.description.link-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24007,
        slug: "description-item-failed",
        tag: "app.description.item-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24008,
        slug: "storage-reset-failed",
        tag: "app.storage.reset-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24021,
        slug: "character-load-failed",
        tag: "character.load-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24022,
        slug: "character-save-failed",
        tag: "character.save-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24023,
        slug: "character-create-failed",
        tag: "character.create-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24024,
        slug: "character-clone-failed",
        tag: "character.clone-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24025,
        slug: "character-delete-failed",
        tag: "character.delete-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24026,
        slug: "report-response-invalid",
        tag: "report.response-invalid",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24027,
        slug: "report-open-link-failed",
        tag: "report.open-link-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24028,
        slug: "report-copy-contact-failed",
        tag: "report.copy-contact-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24029,
        slug: "manual-feedback-document-missing",
        tag: "manual.feedback-document-missing",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24121,
        slug: "locale-db-download-unavailable",
        tag: "app.locale-db.download-unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24122,
        slug: "locale-db-download-integrity",
        tag: "app.locale-db.download-integrity",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24123,
        slug: "agent-db-download-unavailable",
        tag: "app.agent-db.download-unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24124,
        slug: "agent-db-download-integrity",
        tag: "app.agent-db.download-integrity",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24125,
        slug: "announcement-body-load-failed",
        tag: "app.announcement.body-load-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 24126,
        slug: "data-readiness-collection-decode-failed",
        tag: "app.data-readiness.collection-decode-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 30001,
        slug: "platform-account-invalid-credentials",
        tag: "platform.account.invalid-credentials",
        severity: ErrorSeverity::Error,
        http_status: Some(401),
    },
    ErrorDefinition {
        id: 30002,
        slug: "platform-account-rate-limited",
        tag: "platform.account.rate-limited",
        severity: ErrorSeverity::Warning,
        http_status: Some(429),
    },
    ErrorDefinition {
        id: 30003,
        slug: "platform-account-bad-request",
        tag: "platform.account.bad-request",
        severity: ErrorSeverity::Error,
        http_status: Some(400),
    },
    ErrorDefinition {
        id: 30004,
        slug: "platform-account-email-taken",
        tag: "platform.account.email-taken",
        severity: ErrorSeverity::Error,
        http_status: Some(409),
    },
    ErrorDefinition {
        id: 30005,
        slug: "platform-account-already-verified",
        tag: "platform.account.already-verified",
        severity: ErrorSeverity::Error,
        http_status: Some(409),
    },
    ErrorDefinition {
        id: 30006,
        slug: "platform-account-email-unverified",
        tag: "platform.account.email-unverified",
        severity: ErrorSeverity::Error,
        http_status: Some(403),
    },
    ErrorDefinition {
        id: 30007,
        slug: "platform-account-otp-invalid",
        tag: "platform.account.otp-invalid",
        severity: ErrorSeverity::Error,
        http_status: Some(401),
    },
    ErrorDefinition {
        id: 30008,
        slug: "platform-account-otp-expired",
        tag: "platform.account.otp-expired",
        severity: ErrorSeverity::Error,
        http_status: Some(401),
    },
    ErrorDefinition {
        id: 30009,
        slug: "platform-account-refresh-token-invalid",
        tag: "platform.account.invalid-token",
        severity: ErrorSeverity::Error,
        http_status: Some(401),
    },
    ErrorDefinition {
        id: 30010,
        slug: "platform-account-access-token-invalid",
        tag: "platform.account.invalid-token",
        severity: ErrorSeverity::Error,
        http_status: Some(401),
    },
    ErrorDefinition {
        id: 30011,
        slug: "platform-account-access-token-stale",
        tag: "platform.account.invalid-token",
        severity: ErrorSeverity::Error,
        http_status: Some(401),
    },
    ErrorDefinition {
        id: 30012,
        slug: "platform-account-deregister-invalid-credentials",
        tag: "platform.account.invalid-credentials",
        severity: ErrorSeverity::Error,
        http_status: Some(401),
    },
    ErrorDefinition {
        id: 30013,
        slug: "platform-account-permission-denied",
        tag: "platform.account.permission-denied",
        severity: ErrorSeverity::Error,
        http_status: Some(403),
    },
    ErrorDefinition {
        id: 31001,
        slug: "platform-public-bad-request",
        tag: "platform.public.bad-request",
        severity: ErrorSeverity::Error,
        http_status: Some(400),
    },
    ErrorDefinition {
        id: 31002,
        slug: "platform-public-not-found",
        tag: "platform.public.not-found",
        severity: ErrorSeverity::Error,
        http_status: Some(404),
    },
    ErrorDefinition {
        id: 31003,
        slug: "platform-public-forbidden",
        tag: "platform.public.forbidden",
        severity: ErrorSeverity::Error,
        http_status: Some(403),
    },
    ErrorDefinition {
        id: 31004,
        slug: "platform-public-fit-storage-request-failed",
        tag: "platform.public.fit-storage-request-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 32001,
        slug: "platform-fit-storage-malformed-request",
        tag: "platform.fit-storage.bad-request",
        severity: ErrorSeverity::Error,
        http_status: Some(400),
    },
    ErrorDefinition {
        id: 32002,
        slug: "platform-fit-storage-invalid-fit-structure",
        tag: "platform.fit-storage.bad-request",
        severity: ErrorSeverity::Error,
        http_status: Some(400),
    },
    ErrorDefinition {
        id: 32003,
        slug: "platform-fit-storage-invalid-snapshot-hash",
        tag: "platform.fit-storage.bad-request",
        severity: ErrorSeverity::Error,
        http_status: Some(400),
    },
    ErrorDefinition {
        id: 32004,
        slug: "platform-fit-storage-snapshot-incomplete",
        tag: "platform.fit-storage.snapshot-incomplete",
        severity: ErrorSeverity::Error,
        http_status: Some(409),
    },
    ErrorDefinition {
        id: 32005,
        slug: "platform-fit-storage-unknown-type",
        tag: "platform.fit-storage.unknown-type",
        severity: ErrorSeverity::Error,
        http_status: Some(422),
    },
    ErrorDefinition {
        id: 32006,
        slug: "platform-fit-storage-validation-failed",
        tag: "platform.fit-storage.validation-failed",
        severity: ErrorSeverity::Error,
        http_status: Some(422),
    },
    ErrorDefinition {
        id: 32007,
        slug: "platform-fit-storage-fit-not-found",
        tag: "platform.fit-storage.not-found",
        severity: ErrorSeverity::Error,
        http_status: Some(404),
    },
    ErrorDefinition {
        id: 32008,
        slug: "platform-fit-storage-route-not-found",
        tag: "platform.fit-storage.not-found",
        severity: ErrorSeverity::Error,
        http_status: Some(404),
    },
    ErrorDefinition {
        id: 33001,
        slug: "issue-redirect-invalid-json",
        tag: "issue.redirect.invalid-json",
        severity: ErrorSeverity::Error,
        http_status: Some(400),
    },
    ErrorDefinition {
        id: 33002,
        slug: "issue-redirect-validation-failed",
        tag: "issue.redirect.validation-failed",
        severity: ErrorSeverity::Error,
        http_status: Some(400),
    },
    ErrorDefinition {
        id: 33003,
        slug: "issue-redirect-misconfigured",
        tag: "issue.redirect.misconfigured",
        severity: ErrorSeverity::Error,
        http_status: Some(500),
    },
    ErrorDefinition {
        id: 34001,
        slug: "data-sync-auth-unauthorized",
        tag: "data-sync.auth.unauthorized",
        severity: ErrorSeverity::Error,
        http_status: Some(401),
    },
    ErrorDefinition {
        id: 34002,
        slug: "data-sync-upgrade-required",
        tag: "data-sync.upgrade-required",
        severity: ErrorSeverity::Error,
        http_status: Some(426),
    },
    ErrorDefinition {
        id: 34003,
        slug: "data-sync-snapshot-invalid-selector",
        tag: "data-sync.snapshot.invalid-selector",
        severity: ErrorSeverity::Error,
        http_status: Some(400),
    },
    ErrorDefinition {
        id: 34004,
        slug: "data-sync-frame-invalid-json",
        tag: "data-sync.frame.invalid-json",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 34005,
        slug: "data-sync-frame-validation-failed",
        tag: "data-sync.frame.validation-failed",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 34006,
        slug: "data-sync-content-invalid-base64",
        tag: "data-sync.content.invalid-base64",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 34007,
        slug: "data-sync-content-hash-mismatch",
        tag: "data-sync.content.hash-mismatch",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 34008,
        slug: "data-sync-content-malformed-index",
        tag: "data-sync.content.malformed-index",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 34009,
        slug: "data-sync-content-metadata-mismatch",
        tag: "data-sync.content.metadata-mismatch",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 34010,
        slug: "data-sync-snapshot-already-complete",
        tag: "data-sync.snapshot.already-complete",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 34011,
        slug: "data-sync-register-duplicate-links",
        tag: "data-sync.register.duplicate-links",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 34012,
        slug: "data-sync-register-unknown-blobs",
        tag: "data-sync.register.unknown-blobs",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 34013,
        slug: "data-sync-snapshot-incomplete",
        tag: "data-sync.snapshot.incomplete",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 35001,
        slug: "release-misconfigured",
        tag: "release.misconfigured",
        severity: ErrorSeverity::Error,
        http_status: Some(500),
    },
    ErrorDefinition {
        id: 35002,
        slug: "release-registry-not-found",
        tag: "release.registry.not-found",
        severity: ErrorSeverity::Error,
        http_status: Some(404),
    },
    ErrorDefinition {
        id: 35003,
        slug: "release-channel-unavailable",
        tag: "release.channel.unavailable",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
    ErrorDefinition {
        id: 35004,
        slug: "release-channel-not-found",
        tag: "release.channel.not-found",
        severity: ErrorSeverity::Error,
        http_status: Some(404),
    },
    ErrorDefinition {
        id: 35005,
        slug: "release-variant-not-found",
        tag: "release.variant.not-found",
        severity: ErrorSeverity::Error,
        http_status: Some(404),
    },
    ErrorDefinition {
        id: 35006,
        slug: "release-stale-content-hash",
        tag: "release.content-hash.stale",
        severity: ErrorSeverity::Error,
        http_status: Some(404),
    },
    ErrorDefinition {
        id: 35007,
        slug: "release-blob-not-found",
        tag: "release.blob.not-found",
        severity: ErrorSeverity::Error,
        http_status: Some(404),
    },
    ErrorDefinition {
        id: 36001,
        slug: "email-filter-subject-prefix",
        tag: "email.filter.subject-prefix",
        severity: ErrorSeverity::Error,
        http_status: None,
    },
];

pub fn error_definition_by_id(id: u32) -> Option<ErrorDefinition> {
    ERROR_DEFINITIONS
        .iter()
        .find(|definition| definition.id == id)
        .copied()
}

pub mod factories {
    use super::ErrorId;
    use crate::runtime::ErrorInfo;
    use serde_json::Value;

    pub fn unexpected() -> ErrorInfo {
        ErrorInfo::new(ErrorId::Unexpected)
    }
    pub fn network_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::NetworkUnavailable)
    }
    pub fn fit_import_format_error(line: Option<u32>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::FitImportFormatError);
        if let Some(value) = line {
            _error_info
                .attributes
                .insert("line".to_owned(), Value::from(value));
        }
        _error_info
    }
    pub fn fit_import_unknown_type(type_name: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::FitImportUnknownType);
        _error_info
            .attributes
            .insert("type_name".to_owned(), Value::from(type_name.into()));
        _error_info
    }
    pub fn fit_import_empty_input() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportEmptyInput)
    }
    pub fn fit_import_fitting_link_unsupported() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportFittingLinkUnsupported)
    }
    pub fn fit_import_efa_version_unsupported(version: Option<u32>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::FitImportEfaVersionUnsupported);
        if let Some(value) = version {
            _error_info
                .attributes
                .insert("version".to_owned(), Value::from(value));
        }
        _error_info
    }
    pub fn fit_import_efa_payload_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportEfaPayloadInvalid)
    }
    pub fn fit_import_eft_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportEftInvalid)
    }
    pub fn fit_import_ship_unavailable(ship_name: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::FitImportShipUnavailable);
        _error_info
            .attributes
            .insert("ship_name".to_owned(), Value::from(ship_name.into()));
        _error_info
    }
    pub fn fit_import_data_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportDataUnavailable)
    }
    pub fn fit_import_killmail_empty_input() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportKillmailEmptyInput)
    }
    pub fn fit_import_killmail_invalid_url() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportKillmailInvalidUrl)
    }
    pub fn fit_import_killmail_not_found(killmail_id: u32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::FitImportKillmailNotFound);
        _error_info
            .attributes
            .insert("killmail_id".to_owned(), Value::from(killmail_id));
        _error_info
    }
    pub fn fit_import_killmail_fetch_blocked() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportKillmailFetchBlocked)
    }
    pub fn fit_import_killmail_fetch_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportKillmailFetchFailed)
    }
    pub fn fit_import_killmail_invalid_json() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportKillmailInvalidJson)
    }
    pub fn fit_import_killmail_upstream_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportKillmailUpstreamInvalid)
    }
    pub fn fit_import_killmail_ship_unavailable(ship_type_id: u32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::FitImportKillmailShipUnavailable);
        _error_info
            .attributes
            .insert("ship_type_id".to_owned(), Value::from(ship_type_id));
        _error_info
    }
    pub fn fit_import_killmail_data_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitImportKillmailDataUnavailable)
    }
    pub fn fit_link_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitLinkInvalid)
    }
    pub fn fit_link_not_found() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitLinkNotFound)
    }
    pub fn fit_link_payload_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitLinkPayloadInvalid)
    }
    pub fn fit_link_version_unsupported(version: Option<u32>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::FitLinkVersionUnsupported);
        if let Some(value) = version {
            _error_info
                .attributes
                .insert("version".to_owned(), Value::from(value));
        }
        _error_info
    }
    pub fn fit_upload_data_not_ready() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitUploadDataNotReady)
    }
    pub fn fit_share_load_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::FitShareLoadFailed)
    }
    pub fn native_engine_initialization_failed(source: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::NativeEngineInitializationFailed);
        _error_info
            .attributes
            .insert("source".to_owned(), Value::from(source.into()));
        _error_info
    }
    pub fn chat_model_listing_failed(provider: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ChatModelListingFailed);
        _error_info
            .attributes
            .insert("provider".to_owned(), Value::from(provider.into()));
        _error_info
    }
    pub fn chat_model_listing_config_invalid(
        provider: impl Into<String>,
        field: Option<impl Into<String>>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ChatModelListingConfigInvalid);
        _error_info
            .attributes
            .insert("provider".to_owned(), Value::from(provider.into()));
        if let Some(value) = field {
            _error_info
                .attributes
                .insert("field".to_owned(), Value::from(value.into()));
        }
        _error_info
    }
    pub fn chat_session_config_invalid(
        provider: impl Into<String>,
        field: Option<impl Into<String>>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ChatSessionConfigInvalid);
        _error_info
            .attributes
            .insert("provider".to_owned(), Value::from(provider.into()));
        if let Some(value) = field {
            _error_info
                .attributes
                .insert("field".to_owned(), Value::from(value.into()));
        }
        _error_info
    }
    pub fn chat_completion_failed(provider: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ChatCompletionFailed);
        _error_info
            .attributes
            .insert("provider".to_owned(), Value::from(provider.into()));
        _error_info
    }
    pub fn chat_stream_failed(provider: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ChatStreamFailed);
        _error_info
            .attributes
            .insert("provider".to_owned(), Value::from(provider.into()));
        _error_info
    }
    pub fn catalog_not_found(path: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::CatalogNotFound);
        _error_info
            .attributes
            .insert("path".to_owned(), Value::from(path.into()));
        _error_info
    }
    pub fn catalog_http_error(path: impl Into<String>, status_code: Option<u32>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::CatalogHttpError);
        _error_info
            .attributes
            .insert("path".to_owned(), Value::from(path.into()));
        if let Some(value) = status_code {
            _error_info
                .attributes
                .insert("status_code".to_owned(), Value::from(value));
        }
        _error_info
    }
    pub fn catalog_schema_error(path: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::CatalogSchemaError);
        _error_info
            .attributes
            .insert("path".to_owned(), Value::from(path.into()));
        _error_info
    }
    pub fn resource_index_unsupported(format_version: u32, max_supported: u32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ResourceIndexUnsupported);
        _error_info
            .attributes
            .insert("format_version".to_owned(), Value::from(format_version));
        _error_info
            .attributes
            .insert("max_supported".to_owned(), Value::from(max_supported));
        _error_info
    }
    pub fn resource_index_legacy(format_version: u32, min_supported: u32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ResourceIndexLegacy);
        _error_info
            .attributes
            .insert("format_version".to_owned(), Value::from(format_version));
        _error_info
            .attributes
            .insert("min_supported".to_owned(), Value::from(min_supported));
        _error_info
    }
    pub fn provisioning_checkout_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ProvisioningCheckoutFailed)
    }
    pub fn generation_navigation_schema() -> ErrorInfo {
        ErrorInfo::new(ErrorId::GenerationNavigationSchema)
    }
    pub fn welcome_provisioning_checkout_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::WelcomeProvisioningCheckoutFailed)
    }
    pub fn provisioning_blobs_incomplete(count: u32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ProvisioningBlobsIncomplete);
        _error_info
            .attributes
            .insert("count".to_owned(), Value::from(count));
        _error_info
    }
    pub fn welcome_provisioning_incomplete(blob_count: u32, server_count: u32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::WelcomeProvisioningIncomplete);
        _error_info
            .attributes
            .insert("blob_count".to_owned(), Value::from(blob_count));
        _error_info
            .attributes
            .insert("server_count".to_owned(), Value::from(server_count));
        _error_info
    }
    pub fn provisioning_index_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ProvisioningIndexInvalid)
    }
    pub fn welcome_provisioning_index_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::WelcomeProvisioningIndexInvalid)
    }
    pub fn channel_catalog_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ChannelCatalogInvalid)
    }
    pub fn channel_catalog_missing() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ChannelCatalogMissing)
    }
    pub fn channel_catalog_write_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ChannelCatalogWriteFailed)
    }
    pub fn checkout_not_found() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CheckoutNotFound)
    }
    pub fn checkout_server_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CheckoutServerUnavailable)
    }
    pub fn checkout_history_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CheckoutHistoryUnavailable)
    }
    pub fn checkout_update_data_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CheckoutUpdateDataUnavailable)
    }
    pub fn checkout_update_download_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CheckoutUpdateDownloadFailed)
    }
    pub fn checkout_resource_index_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CheckoutResourceIndexInvalid)
    }
    pub fn repository_registry_corrupt() -> ErrorInfo {
        ErrorInfo::new(ErrorId::RepositoryRegistryCorrupt)
    }
    pub fn repository_initialization_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::RepositoryInitializationFailed)
    }
    pub fn release_index_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ReleaseIndexInvalid)
    }
    pub fn repository_schema_write_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::RepositorySchemaWriteFailed)
    }
    pub fn repository_clear_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::RepositoryClearFailed)
    }
    pub fn repository_migration_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::RepositoryMigrationFailed)
    }
    pub fn app_update_no_artifact() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateNoArtifact)
    }
    pub fn app_update_no_android_apk() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateNoAndroidApk)
    }
    pub fn app_update_download_failed(status_code: Option<u32>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::AppUpdateDownloadFailed);
        if let Some(value) = status_code {
            _error_info
                .attributes
                .insert("status_code".to_owned(), Value::from(value));
        }
        _error_info
    }
    pub fn app_update_download_incomplete(expected_bytes: u32, received_bytes: u32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::AppUpdateDownloadIncomplete);
        _error_info
            .attributes
            .insert("expected_bytes".to_owned(), Value::from(expected_bytes));
        _error_info
            .attributes
            .insert("received_bytes".to_owned(), Value::from(received_bytes));
        _error_info
    }
    pub fn app_update_download_storage() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateDownloadStorage)
    }
    pub fn app_update_verification_failed(
        expected_hash: Option<impl Into<String>>,
        actual_hash: Option<impl Into<String>>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::AppUpdateVerificationFailed);
        if let Some(value) = expected_hash {
            _error_info
                .attributes
                .insert("expected_hash".to_owned(), Value::from(value.into()));
        }
        if let Some(value) = actual_hash {
            _error_info
                .attributes
                .insert("actual_hash".to_owned(), Value::from(value.into()));
        }
        _error_info
    }
    pub fn app_update_artifact_missing() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateArtifactMissing)
    }
    pub fn app_update_install_permission() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateInstallPermission)
    }
    pub fn app_update_open_settings_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateOpenSettingsFailed)
    }
    pub fn app_update_install_failed(code: Option<impl Into<String>>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::AppUpdateInstallFailed);
        if let Some(value) = code {
            _error_info
                .attributes
                .insert("code".to_owned(), Value::from(value.into()));
        }
        _error_info
    }
    pub fn app_update_check_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateCheckFailed)
    }
    pub fn app_update_version_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateVersionInvalid)
    }
    pub fn app_update_open_link_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateOpenLinkFailed)
    }
    pub fn app_update_copy_link_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateCopyLinkFailed)
    }
    pub fn app_update_verification_read_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AppUpdateVerificationReadFailed)
    }
    pub fn storage_root_conflict() -> ErrorInfo {
        ErrorInfo::new(ErrorId::StorageRootConflict)
    }
    pub fn storage_root_move_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::StorageRootMoveFailed)
    }
    pub fn storage_root_preference_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::StorageRootPreferenceFailed)
    }
    pub fn description_link_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::DescriptionLinkFailed)
    }
    pub fn description_item_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::DescriptionItemFailed)
    }
    pub fn storage_reset_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::StorageResetFailed)
    }
    pub fn character_load_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CharacterLoadFailed)
    }
    pub fn character_save_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CharacterSaveFailed)
    }
    pub fn character_create_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CharacterCreateFailed)
    }
    pub fn character_clone_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CharacterCloneFailed)
    }
    pub fn character_delete_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::CharacterDeleteFailed)
    }
    pub fn report_response_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ReportResponseInvalid)
    }
    pub fn report_open_link_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ReportOpenLinkFailed)
    }
    pub fn report_copy_contact_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ReportCopyContactFailed)
    }
    pub fn manual_feedback_document_missing() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ManualFeedbackDocumentMissing)
    }
    pub fn locale_db_download_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::LocaleDbDownloadUnavailable)
    }
    pub fn locale_db_download_integrity() -> ErrorInfo {
        ErrorInfo::new(ErrorId::LocaleDbDownloadIntegrity)
    }
    pub fn agent_db_download_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AgentDbDownloadUnavailable)
    }
    pub fn agent_db_download_integrity() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AgentDbDownloadIntegrity)
    }
    pub fn announcement_body_load_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::AnnouncementBodyLoadFailed)
    }
    pub fn data_readiness_collection_decode_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::DataReadinessCollectionDecodeFailed)
    }
    pub fn platform_account_invalid_credentials() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountInvalidCredentials)
    }
    pub fn platform_account_rate_limited(retry_after_seconds: u32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::PlatformAccountRateLimited);
        _error_info.attributes.insert(
            "retry_after_seconds".to_owned(),
            Value::from(retry_after_seconds),
        );
        _error_info
    }
    pub fn platform_account_bad_request() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountBadRequest)
    }
    pub fn platform_account_email_taken() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountEmailTaken)
    }
    pub fn platform_account_already_verified() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountAlreadyVerified)
    }
    pub fn platform_account_email_unverified() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountEmailUnverified)
    }
    pub fn platform_account_otp_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountOtpInvalid)
    }
    pub fn platform_account_otp_expired() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountOtpExpired)
    }
    pub fn platform_account_refresh_token_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountRefreshTokenInvalid)
    }
    pub fn platform_account_access_token_invalid() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountAccessTokenInvalid)
    }
    pub fn platform_account_access_token_stale() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountAccessTokenStale)
    }
    pub fn platform_account_deregister_invalid_credentials() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformAccountDeregisterInvalidCredentials)
    }
    pub fn platform_account_permission_denied(action: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::PlatformAccountPermissionDenied);
        _error_info
            .attributes
            .insert("action".to_owned(), Value::from(action.into()));
        _error_info
    }
    pub fn platform_public_bad_request() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformPublicBadRequest)
    }
    pub fn platform_public_not_found(resource: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::PlatformPublicNotFound);
        _error_info
            .attributes
            .insert("resource".to_owned(), Value::from(resource.into()));
        _error_info
    }
    pub fn platform_public_forbidden(action: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::PlatformPublicForbidden);
        _error_info
            .attributes
            .insert("action".to_owned(), Value::from(action.into()));
        _error_info
    }
    pub fn platform_public_fit_storage_request_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformPublicFitStorageRequestFailed)
    }
    pub fn platform_fit_storage_malformed_request() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformFitStorageMalformedRequest)
    }
    pub fn platform_fit_storage_invalid_fit_structure() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformFitStorageInvalidFitStructure)
    }
    pub fn platform_fit_storage_invalid_snapshot_hash() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformFitStorageInvalidSnapshotHash)
    }
    pub fn platform_fit_storage_snapshot_incomplete(
        server_id: impl Into<String>,
        snapshot_hash: impl Into<String>,
        latest_snapshot_hash: Option<impl Into<String>>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::PlatformFitStorageSnapshotIncomplete);
        _error_info
            .attributes
            .insert("server_id".to_owned(), Value::from(server_id.into()));
        _error_info.attributes.insert(
            "snapshot_hash".to_owned(),
            Value::from(snapshot_hash.into()),
        );
        if let Some(value) = latest_snapshot_hash {
            _error_info
                .attributes
                .insert("latest_snapshot_hash".to_owned(), Value::from(value.into()));
        }
        _error_info
    }
    pub fn platform_fit_storage_unknown_type(type_id: i32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::PlatformFitStorageUnknownType);
        _error_info
            .attributes
            .insert("type_id".to_owned(), Value::from(type_id));
        _error_info
    }
    pub fn platform_fit_storage_validation_failed(issue_count: u32) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::PlatformFitStorageValidationFailed);
        _error_info
            .attributes
            .insert("issue_count".to_owned(), Value::from(issue_count));
        _error_info
    }
    pub fn platform_fit_storage_fit_not_found(fit_hash: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::PlatformFitStorageFitNotFound);
        _error_info
            .attributes
            .insert("fit_hash".to_owned(), Value::from(fit_hash.into()));
        _error_info
    }
    pub fn platform_fit_storage_route_not_found() -> ErrorInfo {
        ErrorInfo::new(ErrorId::PlatformFitStorageRouteNotFound)
    }
    pub fn issue_redirect_invalid_json() -> ErrorInfo {
        ErrorInfo::new(ErrorId::IssueRedirectInvalidJson)
    }
    pub fn issue_redirect_validation_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::IssueRedirectValidationFailed)
    }
    pub fn issue_redirect_misconfigured() -> ErrorInfo {
        ErrorInfo::new(ErrorId::IssueRedirectMisconfigured)
    }
    pub fn data_sync_auth_unauthorized() -> ErrorInfo {
        ErrorInfo::new(ErrorId::DataSyncAuthUnauthorized)
    }
    pub fn data_sync_upgrade_required() -> ErrorInfo {
        ErrorInfo::new(ErrorId::DataSyncUpgradeRequired)
    }
    pub fn data_sync_snapshot_invalid_selector() -> ErrorInfo {
        ErrorInfo::new(ErrorId::DataSyncSnapshotInvalidSelector)
    }
    pub fn data_sync_frame_invalid_json() -> ErrorInfo {
        ErrorInfo::new(ErrorId::DataSyncFrameInvalidJson)
    }
    pub fn data_sync_frame_validation_failed() -> ErrorInfo {
        ErrorInfo::new(ErrorId::DataSyncFrameValidationFailed)
    }
    pub fn data_sync_content_invalid_base64(
        family: impl Into<String>,
        content_hash: impl Into<String>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::DataSyncContentInvalidBase64);
        _error_info
            .attributes
            .insert("family".to_owned(), Value::from(family.into()));
        _error_info
            .attributes
            .insert("content_hash".to_owned(), Value::from(content_hash.into()));
        _error_info
    }
    pub fn data_sync_content_hash_mismatch(
        family: impl Into<String>,
        content_hash: impl Into<String>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::DataSyncContentHashMismatch);
        _error_info
            .attributes
            .insert("family".to_owned(), Value::from(family.into()));
        _error_info
            .attributes
            .insert("content_hash".to_owned(), Value::from(content_hash.into()));
        _error_info
    }
    pub fn data_sync_content_malformed_index(
        family: impl Into<String>,
        content_hash: impl Into<String>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::DataSyncContentMalformedIndex);
        _error_info
            .attributes
            .insert("family".to_owned(), Value::from(family.into()));
        _error_info
            .attributes
            .insert("content_hash".to_owned(), Value::from(content_hash.into()));
        _error_info
    }
    pub fn data_sync_content_metadata_mismatch(
        family: impl Into<String>,
        content_hash: impl Into<String>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::DataSyncContentMetadataMismatch);
        _error_info
            .attributes
            .insert("family".to_owned(), Value::from(family.into()));
        _error_info
            .attributes
            .insert("content_hash".to_owned(), Value::from(content_hash.into()));
        _error_info
    }
    pub fn data_sync_snapshot_already_complete(
        server_id: impl Into<String>,
        snapshot_hash: impl Into<String>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::DataSyncSnapshotAlreadyComplete);
        _error_info
            .attributes
            .insert("server_id".to_owned(), Value::from(server_id.into()));
        _error_info.attributes.insert(
            "snapshot_hash".to_owned(),
            Value::from(snapshot_hash.into()),
        );
        _error_info
    }
    pub fn data_sync_register_duplicate_links(
        server_id: impl Into<String>,
        snapshot_hash: impl Into<String>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::DataSyncRegisterDuplicateLinks);
        _error_info
            .attributes
            .insert("server_id".to_owned(), Value::from(server_id.into()));
        _error_info.attributes.insert(
            "snapshot_hash".to_owned(),
            Value::from(snapshot_hash.into()),
        );
        _error_info
    }
    pub fn data_sync_register_unknown_blobs(
        server_id: impl Into<String>,
        snapshot_hash: impl Into<String>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::DataSyncRegisterUnknownBlobs);
        _error_info
            .attributes
            .insert("server_id".to_owned(), Value::from(server_id.into()));
        _error_info.attributes.insert(
            "snapshot_hash".to_owned(),
            Value::from(snapshot_hash.into()),
        );
        _error_info
    }
    pub fn data_sync_snapshot_incomplete(
        server_id: impl Into<String>,
        snapshot_hash: impl Into<String>,
        expected: u32,
        registered: u32,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::DataSyncSnapshotIncomplete);
        _error_info
            .attributes
            .insert("server_id".to_owned(), Value::from(server_id.into()));
        _error_info.attributes.insert(
            "snapshot_hash".to_owned(),
            Value::from(snapshot_hash.into()),
        );
        _error_info
            .attributes
            .insert("expected".to_owned(), Value::from(expected));
        _error_info
            .attributes
            .insert("registered".to_owned(), Value::from(registered));
        _error_info
    }
    pub fn release_misconfigured() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ReleaseMisconfigured)
    }
    pub fn release_registry_not_found() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ReleaseRegistryNotFound)
    }
    pub fn release_channel_unavailable() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ReleaseChannelUnavailable)
    }
    pub fn release_channel_not_found(channel: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ReleaseChannelNotFound);
        _error_info
            .attributes
            .insert("channel".to_owned(), Value::from(channel.into()));
        _error_info
    }
    pub fn release_variant_not_found(
        channel: impl Into<String>,
        variant: impl Into<String>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ReleaseVariantNotFound);
        _error_info
            .attributes
            .insert("channel".to_owned(), Value::from(channel.into()));
        _error_info
            .attributes
            .insert("variant".to_owned(), Value::from(variant.into()));
        _error_info
    }
    pub fn release_stale_content_hash(
        channel: impl Into<String>,
        variant: impl Into<String>,
    ) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::ReleaseStaleContentHash);
        _error_info
            .attributes
            .insert("channel".to_owned(), Value::from(channel.into()));
        _error_info
            .attributes
            .insert("variant".to_owned(), Value::from(variant.into()));
        _error_info
    }
    pub fn release_blob_not_found() -> ErrorInfo {
        ErrorInfo::new(ErrorId::ReleaseBlobNotFound)
    }
    pub fn email_filter_subject_prefix(required_prefix: impl Into<String>) -> ErrorInfo {
        let mut _error_info = ErrorInfo::new(ErrorId::EmailFilterSubjectPrefix);
        _error_info.attributes.insert(
            "required_prefix".to_owned(),
            Value::from(required_prefix.into()),
        );
        _error_info
    }
}
