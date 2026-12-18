# App Setting List

> This file is for reference only and is not public documentation for end users.

The settings is defined in `storage/setting/setting.dart > AppSetting` class
and is stored in `<documents>/settings/settings.json`.

## Table of Contents

- [General](#general)
  - [Locale](#locale)
  - [Star map](#star-map)
- [Develop](#develop)
  - [Enable Debug Log](#enable-debug-log)

## General

General settings for the app.

### Locale

The language of the app. This will also affect the locale used for formatting dates and numbers.

- Key: `locale`
- Type: `String (enum Locale)`, generated at `lib/config/locale.dart` by codegen
- Possible Values: See [`efa.config.toml > localizations.supported`](../../efa.config.example.toml).

### Star map

Display preferences apply across data bundles. The selected location, map space and
camera position belong to the open map session.

| Key | Default | Meaning |
| --- | --- | --- |
| `starMapSchematic` | `true` | Use the schematic layout. Set to `false` for the classic X/Z projection. |
| `starMapLines` | `true` | Draw jump lines. |
| `starMapLabels` | `true` | Show location names in addition to the active selection. |
| `starMapColor` | `security` | Color by `security`, `region`, `constellation` or `faction`. |

## Develop

This section is some advanced settings.

**DO NOT CHANGE UNLESS YOU KNOW WHAT YOU ARE DOING.**

### Enable Debug Log

Enable debug log for troubleshooting.
This will log more detailed information to help diagnose issues.

End users might be asked to enable this by support staff when troubleshooting issues.

- Key: `enableDebugLog`
- Type: `bool`
- Default: `false`
