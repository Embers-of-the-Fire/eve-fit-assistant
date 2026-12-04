## What happened

The `/platform/storage/data-sync/sync` route terminates one long-lived WebSocket per sync run. The request reached the route without a WebSocket upgrade, so the worker rejected it with HTTP 426.

## What to do next

Use the sync client (`bootstrap/data/d1`, via `./x ci release-data d1-sync`) or any WebSocket client that sends an `Upgrade: websocket` handshake with the sync token.
