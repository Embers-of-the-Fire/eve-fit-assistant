## What happened

The data-sync worker rejected the request because the `Authorization` bearer token did not match the worker's configured `SYNC_TOKEN` secret.

## What to do next

Verify that the client token — `[d1].token` in `efa.dev.toml`, the `--token` flag, or the `D1_SYNC_TOKEN` CI secret — matches the worker's `SYNC_TOKEN` secret, then rerun the sync.
