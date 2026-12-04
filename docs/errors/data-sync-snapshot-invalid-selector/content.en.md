## What happened

The `GET /platform/storage/data-sync/snapshot` completeness probe was called without a `server_id`, without a `snapshot_hash`, or with a `snapshot_hash` that is not 64 lowercase hexadecimal characters.

## What to do next

Pass both query parameters, with the snapshot hash as the 64-character lowercase hex string used by the sync uploader, and retry the probe.
