## What happened

The account service could not accept the request body: the JSON was malformed, a
required field was missing, or a field failed validation (for example an invalid
email address, a password outside the 10–128 character policy, or a verification
code that is not exactly 6 digits).

## What to do next

Check the request against the endpoint schema and try again. Clients should
validate input before submitting; if the error persists with a well-formed
request, report it as a bug.
