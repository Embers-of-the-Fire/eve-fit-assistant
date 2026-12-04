## What happened

The downloaded update artifact does not match the content hash published in the release index, so
it was discarded instead of being installed. The transfer was corrupted, a proxy modified the
response, or the release metadata changed between the update check and the download.

## What to do next

Retry the download; a corrupted file is deleted and downloaded again from scratch. If verification
keeps failing, run the update check again to refresh the release information, or copy the download
link from the update dialog and verify the artifact in a browser download.
