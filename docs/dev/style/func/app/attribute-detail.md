# Attribute detail

Use the [single-perspective Inspector](../../global/page-archetypes.md#inspector).
The value is the reference; the effect chain explains it. A pilot following a
long chain should be able to check the resulting value without losing their
place in the chain.

```text
Item database                          Search items
Rifter › Attributes
Maximum velocity
Rifter · Navigation
+----------------------+  +--------------------------------------+
| Overview             |  | Effect chain                         |
|----------------------|  |--------------------------------------|
| Current      438 m/s |  | Rifter                       365 m/s |
| Base         365 m/s |  | Navigation IV                   +20% |
| Increase     +73 m/s |  | Current velocity             438 m/s |
| Description        ↕ |  |                                    ↕ |
+----------------------+  +--------------------------------------+
```

The numbers illustrate a fit with a tracked skill modifier. They are not
assumptions about an attribute opened from the database.

- **Identity:** name the attribute and keep the source item identifiable.
  Preserve the fit context that produced the value.
- **Overview:** emphasize the current value when available, otherwise the
  base value. Keep units attached. Show a signed difference only when both
  values exist and their unit supports it. An increase is not necessarily an
  improvement. Follow the values with the description and source information.
- **Examination:** present tracked modifiers in their supplied order. Keep
  this one region, without a perspective selector. When no chain is available,
  say so here; do not infer modifiers from the difference or treat missing
  values as zero.

On desktop keep the shell and open the chain in the inspection area. Keep
the summary beside the chain when helpful, with independent scrolling if
both bodies run long. When constrained, pin a short value summary above the
chain. On compact layouts put the summary before the chain in one scroll
surface under the app bar.

Opening a modifier shows its calculation, including penalties when relevant.
Back restores that modifier in the chain. Returning to
[item detail](./item-detail.md) restores the originating attribute row.
