## What happened

The public API forwards fit submissions to the fit storage service, and that
service answered with a failure that carries no registered identity of its
own (a legacy-only or unreadable error body). The platform adds this identity
while preserving the upstream status and every legacy field — `error`,
`message`, `issues`, `latest_snapshot_hash` — unchanged. A storage failure
that already carries a registered numeric identity is forwarded untouched and
keeps its own ErrorID; this entry never overrides it. Because the upstream
status is preserved, this definition intentionally declares no single HTTP
status.

## What to do next

Read the legacy `error` code for the failure class (for example
`snapshot_incomplete` or `validation_failed`) and follow its guidance, then
retry. If the failure persists, report it with the response details.
