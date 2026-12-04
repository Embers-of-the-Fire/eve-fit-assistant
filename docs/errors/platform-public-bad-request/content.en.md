## What happened

A public platform endpoint rejected the request before processing it: a
malformed path or query parameter (post id, fit hash, ship type id, comment
id, `limit`, `cursor`, `window`, `shipTypeId`, `q`), malformed JSON, or an
invalid comment body (missing, empty, or over the 10 000 code point cap).

## What to do next

Check the request against the endpoint contract and try again. Pagination
cursors are opaque: take them verbatim from a previous response instead of
constructing them. If a well-formed request keeps failing, report it as a bug.
