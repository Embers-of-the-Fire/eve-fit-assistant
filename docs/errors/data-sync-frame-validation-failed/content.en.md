## What happened

A sync frame parsed as JSON but did not match the frame schema: an unknown `type`, a missing or mistyped field, an invalid hash or family, or a payload over the per-frame cap. The reply's legacy `details` field lists the individual schema violations.

## What to do next

Read the `details` entries, correct the frame fields, and resend the frame. Frames are idempotent, so a corrected resend is always safe.
