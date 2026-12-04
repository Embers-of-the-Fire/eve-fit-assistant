## What happened

A `register` or `complete` frame targeted a snapshot whose `complete` marker already froze it. Completed snapshots are immutable: their segment links and entry count can no longer change, so the frame was rejected.

## What to do next

This is expected when a rerun races or retries against an already-finished snapshot — the sync client's `snapshot` probe skips completed snapshots, so a full rerun converges without issuing these frames. If the local data genuinely differs, it is a different snapshot hash; sync it as a new snapshot.
