## What happened

The access token itself verified, but the account state it was issued against
no longer matches: the account's token version was bumped by a password reset,
a token-invalidation event, or account deletion, or the account is no longer
active. Tokens issued before such a change are rejected even within their
15-minute lifetime.

## What to do next

Sign in again; sessions issued before the account change cannot be recovered.
After a password reset, the token pair returned by the reset confirmation is
the only surviving credential.
