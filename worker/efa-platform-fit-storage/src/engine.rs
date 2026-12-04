use std::collections::{HashMap, HashSet};

use eve_fit_os::calculate::Ship;
use eve_fit_os::calculate::item::{FighterAbility, ItemID};
use eve_fit_os::fit as ef;
use eve_fit_os::validate::{
    ValidationErrorKey, ValidationIssue, ValidationIssueKind, ValidationSlotType,
    ValidationWarningKey, validate_fit,
};
use serde_json::{Value, json};

use crate::error::ApiError;
use crate::proto::fit as pb;
use crate::provider::FitDataProvider;

/// Per-group quantity cap for drones/fighters. Legitimate fits stay far below
/// this (≤25 drones from bandwidth, ≤12 fighters per squadron); without a cap,
/// a quantity near u32::MAX would expand into an unbounded Vec in
/// `build_container` and exhaust isolate memory.
const MAX_GROUP_QUANTITY: u32 = 100;

/// Free-text upload limits in Unicode code points. Enforced before
/// canonicalization, so an over-limit upload produces no fit row and no post.
const MAX_FIT_NAME_CODE_POINTS: usize = 100;
const MAX_DESCRIPTION_CODE_POINTS: usize = 4000;

fn is_valid_state(value: i32) -> bool {
    pb::slots::SlotState::is_valid(value)
}

fn rack_capacity(layout: &pb::SnapshotShipLayout, slot_type: i32) -> Option<u32> {
    let capacity = match pb::SlotType::try_from(slot_type) {
        Ok(pb::SlotType::High) => layout.high_slots,
        Ok(pb::SlotType::Medium) => layout.medium_slots,
        Ok(pb::SlotType::Low) => layout.low_slots,
        Ok(pb::SlotType::Rig) => layout.rig_slots,
        Ok(pb::SlotType::Subsystem) => layout.subsystem_slots,
        Ok(pb::SlotType::Service) => layout.service_slots,
        Err(_) => return None,
    };
    Some(capacity)
}

/// Structural validation of the upload: 400 on failure.
pub fn validate_structure(request: &pb::FitUploadRequest) -> Result<(), ApiError> {
    if request.fit_name.is_empty() {
        return Err(ApiError::invalid_fit_structure(
            "fit_name must not be empty",
        ));
    }
    if request.fit_name.chars().count() > MAX_FIT_NAME_CODE_POINTS {
        return Err(ApiError::invalid_fit_structure(format!(
            "fit_name exceeds {MAX_FIT_NAME_CODE_POINTS} code points"
        )));
    }
    if let Some(description) = &request.description {
        if description.chars().count() > MAX_DESCRIPTION_CODE_POINTS {
            return Err(ApiError::invalid_fit_structure(format!(
                "description exceeds {MAX_DESCRIPTION_CODE_POINTS} code points"
            )));
        }
    }
    let state = &request.fit;
    let layout = &state.layout;

    let dynamic_ids: HashSet<u32> = state.dynamic_items.iter().map(|d| d.dynamic_id).collect();

    // A (slot_type, index) pair may be occupied by at most one module.
    // Duplicates would also make the canonical hash order-dependent, since
    // canonical_state's sort_by_key is stable on equal keys.
    let mut occupied_slots: HashSet<(i32, u32)> = HashSet::new();

    for module in &state.modules {
        let capacity = rack_capacity(layout, module.slot_type)
            .ok_or_else(|| ApiError::invalid_fit_structure("invalid module slot_type"))?;
        if module.index >= capacity {
            return Err(ApiError::invalid_fit_structure(format!(
                "module slot index {} out of bounds for slot_type {}",
                module.index, module.slot_type
            )));
        }
        if !occupied_slots.insert((module.slot_type, module.index)) {
            return Err(ApiError::invalid_fit_structure(format!(
                "duplicate module at slot_type {} index {}",
                module.slot_type, module.index
            )));
        }
        if !is_valid_state(module.state) {
            return Err(ApiError::invalid_fit_structure("invalid module slot state"));
        }
        match &module.item {
            Some(pb::fit_module::Item::TypeId(_)) => {}
            Some(pb::fit_module::Item::DynamicId(dynamic_id)) => {
                if !dynamic_ids.contains(dynamic_id) {
                    return Err(ApiError::invalid_fit_structure(format!(
                        "dangling dynamic_id reference: {dynamic_id}"
                    )));
                }
            }
            None => return Err(ApiError::invalid_fit_structure("module without an item")),
        }
        if module.slot_type == pb::SlotType::Subsystem as i32 && module.subsystem_type.is_none() {
            return Err(ApiError::invalid_fit_structure(
                "SUBSYSTEM slot without subsystem_type",
            ));
        }
    }

    for mode in &state.available_tactical_modes {
        if !pb::tactical_mode::TacticalModeVariant::is_valid(mode.variant) {
            return Err(ApiError::invalid_fit_structure(
                "invalid tactical mode variant",
            ));
        }
    }
    if let Some(selected) = state.tactical_mode_type_id {
        if !state
            .available_tactical_modes
            .iter()
            .any(|mode| mode.type_id == selected)
        {
            return Err(ApiError::invalid_fit_structure(
                "tactical_mode_type_id not in available_tactical_modes",
            ));
        }
    }

    // group_id is a u8 derived from the entry index in build_container; reject
    // lists that would overflow it.
    let max_groups = u8::MAX as usize + 1;
    if state.drones.len() > max_groups {
        return Err(ApiError::invalid_fit_structure(format!(
            "drone group count {} exceeds {max_groups}",
            state.drones.len()
        )));
    }
    if state.fighters.len() > max_groups {
        return Err(ApiError::invalid_fit_structure(format!(
            "fighter group count {} exceeds {max_groups}",
            state.fighters.len()
        )));
    }
    for drone in &state.drones {
        if !is_valid_state(drone.state) {
            return Err(ApiError::invalid_fit_structure("invalid drone slot state"));
        }
        if drone.quantity > MAX_GROUP_QUANTITY {
            return Err(ApiError::invalid_fit_structure(format!(
                "drone quantity {} exceeds {MAX_GROUP_QUANTITY}",
                drone.quantity
            )));
        }
    }
    for fighter in &state.fighters {
        if !pb::snapshot_fighter::SquadronGroup::is_valid(fighter.group) {
            return Err(ApiError::invalid_fit_structure(
                "invalid fighter squadron group",
            ));
        }
        if fighter.quantity > MAX_GROUP_QUANTITY {
            return Err(ApiError::invalid_fit_structure(format!(
                "fighter quantity {} exceeds {MAX_GROUP_QUANTITY}",
                fighter.quantity
            )));
        }
        for ability in &fighter.abilities {
            if !pb::snapshot_fighter::Ability::is_valid(*ability) {
                return Err(ApiError::invalid_fit_structure("invalid fighter ability"));
            }
        }
    }
    for implant in &state.implants {
        if !(1..=10).contains(&implant.slot_index) {
            return Err(ApiError::invalid_fit_structure(format!(
                "implant slot_index {} not in 1..=10",
                implant.slot_index
            )));
        }
        if !is_valid_state(implant.state) {
            return Err(ApiError::invalid_fit_structure(
                "invalid implant slot state",
            ));
        }
    }
    for booster in &state.boosters {
        if !is_valid_state(booster.state) {
            return Err(ApiError::invalid_fit_structure(
                "invalid booster slot state",
            ));
        }
    }
    for skill in &state.skills {
        if skill.level > 5 {
            return Err(ApiError::invalid_fit_structure(format!(
                "skill level {} exceeds 5",
                skill.level
            )));
        }
    }

    Ok(())
}

fn item_state(value: i32) -> ef::ItemState {
    match pb::slots::SlotState::try_from(value) {
        Ok(pb::slots::SlotState::Passive) => ef::ItemState::Passive,
        Ok(pb::slots::SlotState::Online) => ef::ItemState::Online,
        Ok(pb::slots::SlotState::Active) => ef::ItemState::Active,
        Ok(pb::slots::SlotState::Overload) => ef::ItemState::Overload,
        Err(_) => ef::ItemState::Passive,
    }
}

fn fighter_ability(abilities: &[i32]) -> FighterAbility {
    let mut flags = FighterAbility::empty();
    for ability in abilities {
        match pb::snapshot_fighter::Ability::try_from(*ability) {
            Ok(pb::snapshot_fighter::Ability::Turret) => flags |= FighterAbility::ATTACK_TURRET,
            Ok(pb::snapshot_fighter::Ability::Missiles) => flags |= FighterAbility::MISSILES,
            Ok(pb::snapshot_fighter::Ability::AttackMissiles) => {
                flags |= FighterAbility::ATTACK_MISSILE
            }
            Ok(pb::snapshot_fighter::Ability::Bomb) => flags |= FighterAbility::BOMB,
            Err(_) => {}
        }
    }
    flags
}

/// `FitState` → `FitContainer`, mirroring
/// `lib/storage/fit/schema.dart::convertToNative`.
pub fn build_container(state: &pb::FitState) -> ef::FitContainer {
    let mut modules = Vec::new();
    for module in &state.modules {
        let slot_type = match pb::SlotType::try_from(module.slot_type) {
            Ok(pb::SlotType::High) => ef::ItemSlotType::High,
            Ok(pb::SlotType::Medium) => ef::ItemSlotType::Medium,
            Ok(pb::SlotType::Low) => ef::ItemSlotType::Low,
            Ok(pb::SlotType::Rig) => ef::ItemSlotType::Rig,
            Ok(pb::SlotType::Subsystem) => ef::ItemSlotType::SubSystem,
            Ok(pb::SlotType::Service) => ef::ItemSlotType::Service,
            Err(_) => continue,
        };
        // PASSIVE rigs are skipped (app convention).
        if slot_type == ef::ItemSlotType::Rig
            && module.state == pb::slots::SlotState::Passive as i32
        {
            continue;
        }
        // Subsystem slots are always fed to the engine as online (app
        // convention, schema.dart::convertModulesToNative).
        let state = if slot_type == ef::ItemSlotType::SubSystem {
            ef::ItemState::Online
        } else {
            item_state(module.state)
        };
        let item_id = match &module.item {
            Some(pb::fit_module::Item::TypeId(type_id)) => ItemID::Item(*type_id as i32),
            Some(pb::fit_module::Item::DynamicId(dynamic_id)) => {
                ItemID::Dynamic(*dynamic_id as i32)
            }
            None => continue,
        };
        modules.push(ef::ItemModule {
            item_id,
            slot: ef::ItemSlot {
                slot_type,
                index: module.index as i32,
            },
            state,
            charge: module.charge_type_id.map(|type_id| ef::ItemCharge {
                type_id: type_id as i32,
            }),
            damage_turns: 0,
        });
    }
    // Selected tactical mode → synthetic module (app convention).
    if let Some(mode) = state.tactical_mode_type_id {
        modules.push(ef::ItemModule {
            item_id: ItemID::Item(mode as i32),
            slot: ef::ItemSlot {
                slot_type: ef::ItemSlotType::TacticalMode,
                index: 0,
            },
            state: ef::ItemState::Online,
            charge: None,
            damage_turns: 0,
        });
    }

    let mut drones = Vec::new();
    for (index, drone) in state.drones.iter().enumerate() {
        for _ in 0..drone.quantity {
            drones.push(ef::ItemDrone {
                item_id: ItemID::Item(drone.type_id as i32),
                group_id: index as u8,
                state: item_state(drone.state),
            });
        }
    }

    let mut fighters = Vec::new();
    for (index, fighter) in state.fighters.iter().enumerate() {
        let ability = fighter_ability(&fighter.abilities);
        for _ in 0..fighter.quantity {
            fighters.push(ef::ItemFighter {
                type_id: fighter.type_id as i32,
                group_id: index as u8,
                ability,
            });
        }
    }

    // PASSIVE implants/boosters are skipped (app convention).
    let mut implants = Vec::new();
    for implant in &state.implants {
        if implant.state == pb::slots::SlotState::Passive as i32 {
            continue;
        }
        if let Some(type_id) = implant.type_id {
            implants.push(ef::ItemImplant {
                type_id: type_id as i32,
                index: implant.slot_index as i32,
            });
        }
    }
    let mut boosters = Vec::new();
    for booster in &state.boosters {
        if booster.state == pb::slots::SlotState::Passive as i32 {
            continue;
        }
        boosters.push(ef::ItemBooster {
            type_id: booster.type_id as i32,
            index: booster.slot_index as i32,
        });
    }

    let skills: HashMap<i32, u8> = state
        .skills
        .iter()
        .map(|skill| (skill.type_id as i32, skill.level as u8))
        .collect();

    // Only dynamic IDs actually referenced by modules, intersected with the
    // submitted dynamic items (app convention).
    let referenced: HashSet<i32> = state
        .modules
        .iter()
        .filter_map(|module| match &module.item {
            Some(pb::fit_module::Item::DynamicId(dynamic_id)) => Some(*dynamic_id as i32),
            _ => None,
        })
        .collect();
    let dynamic: HashMap<i32, ef::DynamicItem> = state
        .dynamic_items
        .iter()
        .filter(|item| referenced.contains(&(item.dynamic_id as i32)))
        .map(|item| {
            (
                item.dynamic_id as i32,
                ef::DynamicItem {
                    base_type: item.base_type_id as i32,
                    resulting_type: item.type_id.map(|t| t as i32).unwrap_or(0),
                    dynamic_attributes: item
                        .attributes
                        .iter()
                        .map(|a| (a.attribute_id, a.value))
                        .collect(),
                },
            )
        })
        .collect();

    let damage_profile = eve_fit_os::calculate::DamageProfile {
        em: state.damage_profile.em,
        explosive: state.damage_profile.explosive,
        kinetic: state.damage_profile.kinetic,
        thermal: state.damage_profile.thermal,
    };

    ef::FitContainer::new(
        ef::ItemFit {
            ship_type_id: state.ship_type_id as i32,
            damage_profile,
            security_status: state.security_status.unwrap_or(0.0),
            modules,
            drones,
            fighters,
            implants,
            boosters,
            // System-wide warfare buffs are deliberately not part of the
            // upload format: snapshot sharing excludes environment effects.
            system_buffs: Vec::new(),
        },
        skills,
        dynamic,
    )
}

/// Wire code for `ValidationSlotType` in the `issues` array. Explicit mapping:
/// Debug output is not a stable representation, and the response payload is
/// part of this crate's API contract.
fn slot_type_code(slot_type: ValidationSlotType) -> &'static str {
    match slot_type {
        ValidationSlotType::High => "High",
        ValidationSlotType::Medium => "Medium",
        ValidationSlotType::Low => "Low",
        ValidationSlotType::Rig => "Rig",
        ValidationSlotType::SubSystem => "SubSystem",
        ValidationSlotType::Service => "Service",
        ValidationSlotType::TacticalMode => "TacticalMode",
        ValidationSlotType::Implant => "Implant",
        ValidationSlotType::Booster => "Booster",
        ValidationSlotType::Drone => "Drone",
        ValidationSlotType::Fighter => "Fighter",
        ValidationSlotType::Ship => "Ship",
    }
}

/// Wire code for `ValidationErrorKey`; carries the variant name only, not its
/// field values.
fn error_kind_code(key: &ValidationErrorKey) -> &'static str {
    match key {
        ValidationErrorKey::IncompatibleChargeSize { .. } => "IncompatibleChargeSize",
        ValidationErrorKey::IncompatibleChargeCapacity { .. } => "IncompatibleChargeCapacity",
        ValidationErrorKey::IncompatibleChargeGroup { .. } => "IncompatibleChargeGroup",
        ValidationErrorKey::TooMuchTurret { .. } => "TooMuchTurret",
        ValidationErrorKey::TooMuchLauncher { .. } => "TooMuchLauncher",
        ValidationErrorKey::ConflictItem { .. } => "ConflictItem",
        ValidationErrorKey::DuplicateBooster { .. } => "DuplicateBooster",
        ValidationErrorKey::IncompatibleShipGroup { .. } => "IncompatibleShipGroup",
        ValidationErrorKey::IncompatibleShipType { .. } => "IncompatibleShipType",
        ValidationErrorKey::IncompatibleRigSize { .. } => "IncompatibleRigSize",
        ValidationErrorKey::PowergridExceeded { .. } => "PowergridExceeded",
        ValidationErrorKey::CpuExceeded { .. } => "CpuExceeded",
        ValidationErrorKey::CalibrationExceeded { .. } => "CalibrationExceeded",
        ValidationErrorKey::DroneBandwidthExceeded { .. } => "DroneBandwidthExceeded",
        ValidationErrorKey::DroneBayExceeded { .. } => "DroneBayExceeded",
        ValidationErrorKey::TooManyActiveDrones { .. } => "TooManyActiveDrones",
        ValidationErrorKey::TooMuchFighterTube { .. } => "TooMuchFighterTube",
        ValidationErrorKey::TooMuchFighterSquadron { .. } => "TooMuchFighterSquadron",
        ValidationErrorKey::StateExceedsMax { .. } => "StateExceedsMax",
        ValidationErrorKey::RequiresActiveIndustrialCore => "RequiresActiveIndustrialCore",
    }
}

fn warning_kind_code(key: &ValidationWarningKey) -> &'static str {
    match key {
        ValidationWarningKey::MissingCharge => "MissingCharge",
    }
}

fn issue_json(issue: &ValidationIssue) -> Value {
    let (severity, kind) = match &issue.kind {
        ValidationIssueKind::Error(key) => ("error", error_kind_code(key)),
        ValidationIssueKind::Warning(key) => ("warning", warning_kind_code(key)),
    };
    json!({
        "slot_type": slot_type_code(issue.slot_type),
        "index": issue.index,
        "severity": severity,
        "kind": kind,
    })
}

/// Run the engine, then validate. Error-level issues
/// → 422 `validation_failed` with the serialized issue list; warnings do not
/// block storage.
pub fn calculate_and_validate(
    container: &ef::FitContainer,
    provider: &FitDataProvider,
) -> Result<(Ship, Vec<Value>), ApiError> {
    let ship = eve_fit_os::calculate::calculate(container, provider);
    let issues = validate_fit(container, &ship, provider);

    let mut errors = Vec::new();
    let mut warnings = Vec::new();
    for issue in &issues {
        match &issue.kind {
            ValidationIssueKind::Error(_) => errors.push(issue_json(issue)),
            ValidationIssueKind::Warning(_) => warnings.push(issue_json(issue)),
        }
    }
    if !errors.is_empty() {
        return Err(ApiError::validation_failed(Value::Array(errors)));
    }
    Ok((ship, warnings))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::proto::fit::fit_module;

    fn layout() -> pb::SnapshotShipLayout {
        pb::SnapshotShipLayout {
            high_slots: 2,
            medium_slots: 2,
            low_slots: 2,
            rig_slots: 2,
            subsystem_slots: 1,
            service_slots: 0,
            turret_hardpoints: 2,
            launcher_hardpoints: 0,
            fighter_tubes: 0,
        }
    }

    fn request(state: pb::FitState) -> pb::FitUploadRequest {
        pb::FitUploadRequest {
            server_id: "tranquility".to_string(),
            snapshot_hash: "abc".to_string(),
            fit_name: "test fit".to_string(),
            description: None,
            last_modified_ms: 1,
            generator: None,
            fit: state,
            allow_latest_snapshot_fallback: None,
        }
    }

    fn state() -> pb::FitState {
        pb::FitState {
            ship_type_id: 100,
            layout: layout(),
            damage_profile: pb::DamageProfile {
                em: 0.25,
                thermal: 0.25,
                kinetic: 0.25,
                explosive: 0.25,
            },
            ..Default::default()
        }
    }

    #[test]
    fn rejects_empty_fit_name() {
        let mut request = request(state());
        request.fit_name = String::new();
        let err = validate_structure(&request).unwrap_err();
        assert_eq!(err.status, 400);
    }

    #[test]
    fn rejects_out_of_bounds_module_index() {
        let mut state = state();
        state.modules.push(pb::FitModule {
            item: Some(fit_module::Item::TypeId(1)),
            slot_type: pb::SlotType::High as i32,
            index: 2,
            state: pb::slots::SlotState::Active as i32,
            charge_type_id: None,
            subsystem_type: None,
        });
        assert!(validate_structure(&request(state)).is_err());
    }

    #[test]
    fn rejects_duplicate_module_slot() {
        let module = |index| pb::FitModule {
            item: Some(fit_module::Item::TypeId(1)),
            slot_type: pb::SlotType::High as i32,
            index,
            state: pb::slots::SlotState::Active as i32,
            charge_type_id: None,
            subsystem_type: None,
        };
        let mut dup = state();
        dup.modules = vec![module(0), module(0)];
        assert!(validate_structure(&request(dup)).is_err());

        let mut distinct = state();
        distinct.modules = vec![module(0), module(1)];
        assert!(validate_structure(&request(distinct)).is_ok());
    }

    #[test]
    fn rejects_subsystem_without_type() {
        let mut without_type = state();
        without_type.modules.push(pb::FitModule {
            item: Some(fit_module::Item::TypeId(1)),
            slot_type: pb::SlotType::Subsystem as i32,
            index: 0,
            state: pb::slots::SlotState::Online as i32,
            charge_type_id: None,
            subsystem_type: None,
        });
        assert!(validate_structure(&request(without_type)).is_err());

        let mut state_with_type = state();
        state_with_type.modules.push(pb::FitModule {
            item: Some(fit_module::Item::TypeId(1)),
            slot_type: pb::SlotType::Subsystem as i32,
            index: 0,
            state: pb::slots::SlotState::Online as i32,
            charge_type_id: None,
            subsystem_type: Some(pb::subsystem::SubsystemType::Core as i32),
        });
        assert!(validate_structure(&request(state_with_type)).is_ok());
    }

    #[test]
    fn rejects_dangling_dynamic_id() {
        let mut state = state();
        state.modules.push(pb::FitModule {
            item: Some(fit_module::Item::DynamicId(9)),
            slot_type: pb::SlotType::Low as i32,
            index: 0,
            state: pb::slots::SlotState::Online as i32,
            charge_type_id: None,
            subsystem_type: None,
        });
        assert!(validate_structure(&request(state)).is_err());
    }

    #[test]
    fn rejects_implant_slot_out_of_range() {
        let mut state = state();
        state.implants.push(pb::FitImplant {
            slot_index: 11,
            type_id: Some(1),
            state: pb::slots::SlotState::Active as i32,
        });
        assert!(validate_structure(&request(state)).is_err());
    }

    #[test]
    fn rejects_skill_level_above_5() {
        let mut state = state();
        state.skills.push(pb::FitSkill {
            type_id: 1,
            level: 6,
        });
        assert!(validate_structure(&request(state)).is_err());
    }

    #[test]
    fn rejects_excessive_drone_and_fighter_quantity() {
        let mut drone_state = state();
        drone_state.drones.push(pb::FitDrone {
            type_id: 5,
            state: pb::slots::SlotState::Active as i32,
            quantity: MAX_GROUP_QUANTITY + 1,
        });
        assert!(validate_structure(&request(drone_state)).is_err());

        let mut fighter_state = state();
        fighter_state.fighters.push(pb::FitFighter {
            type_id: 6,
            quantity: MAX_GROUP_QUANTITY + 1,
            max_squadron_size: 12,
            group: pb::snapshot_fighter::SquadronGroup::Light as i32,
            abilities: vec![],
        });
        assert!(validate_structure(&request(fighter_state)).is_err());

        let mut ok_state = state();
        ok_state.drones.push(pb::FitDrone {
            type_id: 5,
            state: pb::slots::SlotState::Active as i32,
            quantity: MAX_GROUP_QUANTITY,
        });
        assert!(validate_structure(&request(ok_state)).is_ok());
    }

    #[test]
    fn rejects_drone_and_fighter_group_count_overflow() {
        let max_groups = u8::MAX as usize + 1;

        let mut drone_state = state();
        drone_state.drones = (0..=max_groups)
            .map(|i| pb::FitDrone {
                type_id: i as u32,
                state: pb::slots::SlotState::Active as i32,
                quantity: 1,
            })
            .collect();
        assert!(validate_structure(&request(drone_state)).is_err());

        let mut fighter_state = state();
        fighter_state.fighters = (0..=max_groups)
            .map(|i| pb::FitFighter {
                type_id: i as u32,
                quantity: 1,
                max_squadron_size: 12,
                group: pb::snapshot_fighter::SquadronGroup::Light as i32,
                abilities: vec![],
            })
            .collect();
        assert!(validate_structure(&request(fighter_state)).is_err());

        let mut ok_state = state();
        ok_state.drones = (0..max_groups)
            .map(|i| pb::FitDrone {
                type_id: i as u32,
                state: pb::slots::SlotState::Active as i32,
                quantity: 1,
            })
            .collect();
        assert!(validate_structure(&request(ok_state)).is_ok());
    }

    #[test]
    fn rejects_unknown_tactical_mode_selection() {
        let mut without_mode = state();
        without_mode.tactical_mode_type_id = Some(42);
        assert!(validate_structure(&request(without_mode)).is_err());

        let mut with_mode = state();
        with_mode
            .available_tactical_modes
            .push(pb::FitTacticalModeRef {
                type_id: 42,
                variant: pb::tactical_mode::TacticalModeVariant::Defense as i32,
            });
        with_mode.tactical_mode_type_id = Some(42);
        assert!(validate_structure(&request(with_mode)).is_ok());
    }

    #[test]
    fn container_skips_passive_rigs_and_expands_groups() {
        let mut state = state();
        state.modules = vec![
            pb::FitModule {
                item: Some(fit_module::Item::TypeId(1)),
                slot_type: pb::SlotType::Rig as i32,
                index: 0,
                state: pb::slots::SlotState::Passive as i32,
                charge_type_id: None,
                subsystem_type: None,
            },
            pb::FitModule {
                item: Some(fit_module::Item::TypeId(2)),
                slot_type: pb::SlotType::Rig as i32,
                index: 1,
                state: pb::slots::SlotState::Online as i32,
                charge_type_id: None,
                subsystem_type: None,
            },
        ];
        state.drones = vec![pb::FitDrone {
            type_id: 5,
            state: pb::slots::SlotState::Active as i32,
            quantity: 3,
        }];
        state.fighters = vec![pb::FitFighter {
            type_id: 6,
            quantity: 2,
            max_squadron_size: 4,
            group: pb::snapshot_fighter::SquadronGroup::Light as i32,
            abilities: vec![
                pb::snapshot_fighter::Ability::Turret as i32,
                pb::snapshot_fighter::Ability::AttackMissiles as i32,
            ],
        }];
        state.tactical_mode_type_id = None;

        let container = build_container(&state);
        // Only the online rig survives.
        assert_eq!(container.fit.modules.len(), 1);
        assert_eq!(
            container.fit.modules[0].slot.slot_type,
            ef::ItemSlotType::Rig
        );
        assert_eq!(container.fit.modules[0].slot.index, 1);
        // Drone group expansion: 3 items sharing group 0.
        assert_eq!(container.fit.drones.len(), 3);
        assert!(container.fit.drones.iter().all(|d| d.group_id == 0));
        // Fighter group expansion with ability bitmask (TURRET|ATTACK_MISSILE).
        assert_eq!(container.fit.fighters.len(), 2);
        assert!(container.fit.fighters.iter().all(|f| {
            f.ability.contains(FighterAbility::ATTACK_TURRET)
                && f.ability.contains(FighterAbility::ATTACK_MISSILE)
                && !f.ability.contains(FighterAbility::MISSILES)
        }));
    }

    #[test]
    fn container_injects_tactical_mode_as_online_module() {
        let mut state = state();
        state.tactical_mode_type_id = Some(77);
        let container = build_container(&state);
        let mode = &container.fit.modules[0];
        assert_eq!(mode.slot.slot_type, ef::ItemSlotType::TacticalMode);
        assert_eq!(mode.slot.index, 0);
        assert_eq!(mode.state, ef::ItemState::Online);
    }

    #[test]
    fn container_filters_unreferenced_dynamic_items() {
        let mut state = state();
        state.modules = vec![pb::FitModule {
            item: Some(fit_module::Item::DynamicId(1)),
            slot_type: pb::SlotType::Low as i32,
            index: 0,
            state: pb::slots::SlotState::Online as i32,
            charge_type_id: None,
            subsystem_type: None,
        }];
        state.dynamic_items = vec![
            pb::FitDynamicItem {
                dynamic_id: 1,
                base_type_id: 10,
                attributes: vec![pb::FitDynamicAttribute {
                    attribute_id: 6,
                    value: 1.5,
                }],
                type_id: Some(12),
            },
            pb::FitDynamicItem {
                dynamic_id: 2,
                base_type_id: 11,
                attributes: vec![],
                type_id: None,
            },
        ];
        let container = build_container(&state);
        assert_eq!(container.dynamic.len(), 1);
        let item = &container.dynamic[&1];
        assert_eq!(item.base_type, 10);
        assert_eq!(item.dynamic_attributes.get(&6), Some(&1.5));
    }
}
