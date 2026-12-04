## What happened

A `content` frame carried a `content_b64` payload that could not be base64-decoded, so the segment was rejected before any hash verification. Nothing was stored.

## What to do next

Re-encode the segment bytes as standard base64 and resend the frame. The official sync client always produces valid base64, so this indicates a custom or corrupted client.
