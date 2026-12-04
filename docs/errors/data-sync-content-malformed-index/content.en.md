## What happened

A `content` frame's segment bytes passed hash verification, but the embedded entry index is malformed: it declares zero entries, declares more entries than the buffer holds, or its entry ids are not strictly increasing. Readers binary-search this index and stored blobs are immutable, so the worker rejects the segment instead of poisoning the family. Nothing was stored.

## What to do next

Rerun the sync to rebuild and re-upload the segment. If the rejection persists, the folding code produced an invalid index — report the bug with the frame's `family` and `content_hash`.
