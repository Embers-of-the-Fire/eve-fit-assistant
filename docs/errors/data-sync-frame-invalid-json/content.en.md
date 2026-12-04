## What happened

A WebSocket message sent to the sync session could not be parsed as JSON, so no frame was dispatched. The reply carries no frame `id` because the message could not be read.

## What to do next

Fix the client so every frame is one JSON object with a `type` discriminator and a client-chosen integer `id`, then resend the frame. The official sync client (`bootstrap/data/d1`) always sends well-formed frames, so this indicates a custom or corrupted client.
