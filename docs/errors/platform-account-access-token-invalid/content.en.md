## What happened

The request did not carry a usable access token: the `Authorization` header
was missing or malformed, or the bearer token failed signature or expiry
verification (access tokens live 15 minutes).

## What to do next

Refresh the token pair and retry with a fresh access token; clients should do
this automatically when a request fails this way. If refreshing also fails,
sign in again.
