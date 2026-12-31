# Item detail

Use the [Inspector](../../global/page-archetypes.md#inspector). Keep the item
in view while the pilot switches between its properties. A ship makes the
distinction clear: the pilot can check its slot layout while scrolling through
attributes or reviewing skill requirements.

```text
Item database                    Search items
Ships / Frigates      Sort       [Render] Rifter
Meta filters                              Minmatar · Frigate · Tech I
Breacher                         High 3    Mid 3    Low 4    Rig 3
Burst
› Rifter                         Traits    Attributes    Skills
Slasher                                    ──────────
                                 Navigation                 Fitting
                                 Max velocity   365 m/s     CPU   130 tf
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

On desktop, use one detail pane with summary facts above horizontal tabs.
Group attributes into sections such as Navigation, Fitting and Defense. Place
comparable sections side by side where they fit. Keep the collection in place
when switching views. On a fresh inspection start with Traits when available,
otherwise the first available perspective. A requested or restored view takes
precedence. With one or zero perspectives, omit the tab strip.

On compact screens with multiple perspectives, put Overview first in the
tab strip. Move the same content there rather than duplicating it in every
tab.

Selecting an attribute opens [attribute detail](./attribute-detail.md) with
the same item and fit context. Back returns to Attributes at that row, even
if the window changed size. The next Back returns to the originating page,
such as a fit, [database results](./item-database.md), market orders, or
another item's skill tree.
