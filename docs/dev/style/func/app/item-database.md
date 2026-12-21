# Item database

Use the [Explorer](../../global/page-archetypes.md#explorer). **Item database**
is the tool name. Ships and Frigates describe the browsing scope. Changing
scope updates the collection without replacing the page identity.

```text
Item database                                  [ Search items ]
+-------------------+  +--------------------------------------+
| Categories        |  | Ships / Frigates                Sort |
|-------------------|  | Meta filters                         |
| v Ships           |  |--------------------------------------|
|   Corvettes       |  | Breacher                             |
|   > Frigates      |  | Burst                                |
|   Destroyers    ↕ |  | Rifter                             ↕ |
+-------------------+  +--------------------------------------+
```

## Scope and results

On wide layouts, put search beside the title when space permits. The left
tree owns category and group navigation. The right panel owns the current
path, sort controls, meta filters and result rows. Keep the toolbar above
the scrolling results. Expanding the tree does not replace the current list.

On compact layouts, put search below the app bar. Use the category selector
and drill down through groups in the main list. Keep sort and active filters
reachable without scrolling back to the first result.

Distinguish two result modes:

- **Browse:** the path identifies the current category or group. Choosing a
  category starts from that category rather than a previously opened group.
- **Search or explicit sort:** show a flat list. Reflect the category and
  meta filters that actually constrain the rows. A group remembered from
  browsing is not a group filter on flat results. If no rows match, keep
  the query and controls available so the user can broaden the search.

## Opening an item

Opening Rifter leads to [item detail](./item-detail.md). Back restores the
query, filters, sort, browsing path and position of the originating row.
Resizing from a tree to drill-down should reveal the same collection, not
restart at the list of categories. Preserve the expanded branches for the
return to wide layout.
