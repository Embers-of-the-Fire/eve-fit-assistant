## What happened

The session could not be refreshed: the presented refresh token is unknown,
expired (30-day lifetime), already revoked by sign-out or a password reset, or
was rotated out and replayed after its short grace window — which also revokes
the whole session chain as a theft precaution.

## What to do next

Sign in again to obtain a fresh token pair. If this happens repeatedly without
an explicit sign-out, treat it as a possible account-compromise signal and
change the password, which invalidates all sessions.
