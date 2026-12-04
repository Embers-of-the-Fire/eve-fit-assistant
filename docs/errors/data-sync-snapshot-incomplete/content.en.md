## What happened

A `complete` frame declared an `entry_count` that differs from the sum of `entry_count` over the snapshot's registered segment links (or the snapshot has no registered row at all). The worker refuses to freeze a snapshot whose declared count disagrees with its links, so the snapshot stays pending and readers keep treating it as incomplete.

## What to do next

Rerun the sync: it re-uploads missing segments, registers the missing links, and retries the completion, which converges. If the counts still disagree afterwards, the uploader's entry accounting and its folded segments diverge — report the bug with the frame's `server_id` and `snapshot_hash`.
