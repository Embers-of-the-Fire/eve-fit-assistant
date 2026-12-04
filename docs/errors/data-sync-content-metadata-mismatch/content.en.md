## What happened

A `content` frame's segment bytes passed hash verification, but the frame's declared `entry_count`, `first_entry_id`, or `last_entry_id` disagrees with the segment's own parsed index. The hash proves the content, not the metadata, and the stored row would be trusted verbatim by freeze accounting and reader routing — so the frame is rejected before anything is stored.

## What to do next

Rerun the sync to rebuild the segment with metadata derived from its content. If the mismatch persists, the folding code and its metadata disagree — report the bug with the frame's `family` and `content_hash`.
