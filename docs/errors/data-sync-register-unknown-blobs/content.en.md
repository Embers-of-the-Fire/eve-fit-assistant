## What happened

A `register` frame referenced blob ids that do not exist in `folded_blobs` for the link's stated family. Links must point at previously uploaded segments of the same family, so the frame was rejected before writing anything; the reply's legacy `missing` field lists the unknown references.

## What to do next

Upload the missing segments with `content` frames first — the `lookup` frame resolves the blob ids of already-uploaded segments — then resend the `register` frame. A full sync rerun converges automatically.
