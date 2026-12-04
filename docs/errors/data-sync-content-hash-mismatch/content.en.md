## What happened

A `content` frame's decoded bytes do not SHA-256-hash to the frame's declared `content_hash`. The segment was rejected and nothing was stored. This means the payload was corrupted in transit or the segment was folded from different source data than the hash claims.

## What to do next

Rerun the sync: it re-folds the source snapshot and re-uploads the segment, which is idempotent. If the mismatch persists, rebuild the source snapshot data — the local fold and the declared hash disagree.
