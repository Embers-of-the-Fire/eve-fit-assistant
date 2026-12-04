## What happened

The in-app update download was started for a release whose index carries no Android APK artifact
at all. This is normally filtered out before the update flow starts, so seeing it means the
release metadata changed or the check ran against a stale release pointer.

## What to do next

Run the update check again to refresh the release information. If the release genuinely has no
Android APK, download the app manually from the release page or wait for a release that ships
Android artifacts.
