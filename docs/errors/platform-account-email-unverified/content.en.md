## What happened

Sign-in was rejected because the account is still pending email verification.
Only accounts that have confirmed their email address with the 6-digit code
can sign in.

## What to do next

Enter the verification code sent to the address during sign-up. The sign-in
attempt also triggers a best-effort resend of the code; resends are limited by
a cooldown, so a recently sent code is not duplicated. If the code never
arrives, use the resend endpoint or repeat sign-up after the cooldown.
