## What happened

The account holds a qualified permission for the action (for example
`post:delete:own`) but the target resource is outside its scope: deleting
another account's post or comment requires the `all` qualifier, and content
with a deleted author is never "own".

## What to do next

Only modify content the account owns, or use an account whose roles grant the
`all` qualifier (for example a moderator). If the content should be gone,
ask its author or a moderator to delete it.
