## What happened

A `register` frame linked the same blob id more than once within one family. The freeze accounting sums `entry_count` once per link row, so a duplicated link would be double-counted and enumerated twice by readers. The whole frame was rejected before writing anything; the reply's legacy `duplicates` field lists the offending links.

## What to do next

Deduplicate the frame's `segments` so each blob id appears at most once per family, then resend. Replaying identical links across frames remains safe — those are deduplicated by the primary key.
