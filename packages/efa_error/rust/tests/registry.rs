use efa_error::ErrorId;
use efa_error::ErrorInfo;
use efa_error::factories;
use efa_error::format_errno;

#[test]
fn generated_factory_uses_numeric_identity_and_typed_attributes() {
    let format_error = factories::fit_import_format_error(None);
    assert!(format_error.attributes.is_empty());
    let format_error = factories::fit_import_format_error(Some(12));
    assert_eq!(format_error.attributes["line"], 12);

    let error = factories::fit_import_unknown_type("Unknown module");
    assert_eq!(error.id, ErrorId::FitImportUnknownType as u32);
    assert_eq!(error.tag, "fit.import.unknown-type");
    assert_eq!(error.attributes["type_name"], "Unknown module");
}

#[test]
fn errno_uses_unpadded_decimal_identity() {
    assert_eq!(format_errno(1000), "E1000");
    assert_eq!(format_errno(12002), "E12002");
    assert_eq!(format_errno(u32::MAX), "E4294967295");
}

#[test]
fn unknown_ids_remain_representable() {
    assert_eq!(ErrorId::try_from(4_000_000_000), Err(4_000_000_000));
    let unknown = ErrorInfo::unknown(4_000_000_000, "future.unknown");
    assert!(unknown.definition().is_none());
    assert_eq!(unknown.envelope()["error"]["id"], 4_000_000_000_u64);
}

#[test]
fn generated_ids_round_trip() {
    for definition in efa_error::ERROR_DEFINITIONS {
        let id = ErrorId::try_from(definition.id).expect("known ID");
        assert_eq!(id as u32, definition.id);
    }
}
