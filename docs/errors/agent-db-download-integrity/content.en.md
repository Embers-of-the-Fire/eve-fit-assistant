## What happened

The downloaded AI assistant database did not match the content hash recorded in the game-data index, so the app discarded it instead of installing a corrupted file.

## How to fix

Retry the download; a transient transfer error or a stale CDN cache usually resolves on a fresh attempt. If the failure persists, update the game data so the index and the published database match again, then retry. If it still fails, report the ErrorID and attach application logs.
