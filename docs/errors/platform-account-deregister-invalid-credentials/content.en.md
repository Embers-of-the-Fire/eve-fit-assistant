## What happened

Account deletion re-authenticates with the current password on top of the
access token, so a stolen token alone cannot destroy the account. The
submitted password did not match. Failed attempts are rate-limited per
account and network address (5 failures per 30 minutes); successful checks
never consume that budget.

## What to do next

Enter the account's current password and try again. If the password is lost,
use the password-reset flow first; resetting also invalidates the sessions of
anyone else who might hold a token.
