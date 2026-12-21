# Item detail

Use the [Inspector](../../global/page-archetypes.md#inspector). Keep the item
in view while the pilot switches between its properties. A ship makes the
distinction clear: the pilot can check its slot layout while scrolling through
attributes or reviewing skill requirements.

```text
Back to Item database
[Icon] Rifter
       Ship · Frigate · Minmatar · Tech I
+---------------------+  +------------+---------------------------+
| Overview            |  | Traits     | Attributes                |
|---------------------|  | >Attributes|---------------------------|
| Slots / hardpoints  |  | Skills     | Navigation                |
| Market quote        |  |            | Maximum velocity  365 m/s |
| Description       ↕ |  |            | ...                     ↕ |
+---------------------+  +------------+---------------------------+
```

## Content ownership

- **Identity:** name, available icon and concise classification. The return
  destination follows the entry point, which might be a fit rather than the
  database. Keep object-wide actions such as opening a model with the item.
- **Overview:** put useful reference facts first, then a market quote when
  available, then description. Keep the quote's market context and the link
  to orders together. A missing quote does not block inspection. Omit ship
  facts for items that have none.
- **Perspectives:** show Traits, Attributes and Skills in that order when
  available. Traits owns bonuses and their skill basis. Attributes owns
  comparable values and units. Skills owns the prerequisite tree. Include
  dynamic or spool editors only for items that support them; switching views
  must not discard edits.

## Selection and return

On a fresh wide inspection, start with Traits when available, otherwise the
first available perspective. A requested or restored view takes precedence.
Keep the overview and its scroll position independent of the active view.
With one or zero perspectives, follow the simpler Inspector compositions.

On compact screens with multiple perspectives, put Overview first in the
tab strip. Move the same content there rather than duplicating it in every
tab. When the rail becomes horizontal on constrained wide screens, Overview
remains beside the tabs.

Selecting an attribute opens [attribute detail](./attribute-detail.md) with
the same item and fit context. Back returns to Attributes at that row, even
if the window changed size. The next Back returns to the originating page,
such as a fit, [database results](./item-database.md), market orders, or
another item's skill tree.
