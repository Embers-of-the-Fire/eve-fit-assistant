## What happened

The account is signed in, but its resolved permissions do not include the ACL
action the route requires (for example `post:create` or a `post:delete`
qualifier covering the target resource). Permissions derive from the roles
stored on the account; clients should gate their UI on the resolved permission
list rather than on role names.

## What to do next

Use an account whose roles grant the required action, or ask an administrator
to adjust the account's roles. For qualifier-gated actions (own versus all),
verify the target resource belongs to the account before retrying.
