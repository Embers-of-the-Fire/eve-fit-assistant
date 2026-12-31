# Workspace

Workspace is the home of the multipurpose app. It answers **What can I
resume?** The [desktop rail](../../global/desktop.md#navigation-and-history)
answers **Which tool can I open?** Give available tools equal prominence
and access depth. Creating and importing fits belong in Fitting.

## Desktop

Use a [feed](../../global/page-archetypes.md#feed) within the same shell as
the tools. One possible returning pilot's view:

```text
Workspace                       Search workspace              Data   Account

Pinned                                                            Manage pins
┌─────────────────────┐  ┌─────────────────────┐  ┌────────────────────────┐
│ Star map            │  │ Market center       │  │ Item database          │
│ Route preview       │  │ Price history       │  │ Hull render            │
│ Jita → Tama         │  │ Gila sell orders    │  │ Rifter                 │
│ 4 jumps · Low sec   │  │ The Forge · 30 days │  │ Minmatar · Frigate     │
└─────────────────────┘  └─────────────────────┘  └────────────────────────┘

Recent activity                                                     All tools
Merlin sell orders             Market center                         4 min ago
Jita → Uedama                  Star map                             18 min ago
Mining in low security space   AI assistant                         43 min ago
```

The examples illustrate one pilot's choices. Never seed a real account with
these pins, history or prices. A pilot who uses only Fitting can have a feed
entirely about fits. A trader can have one entirely about orders.

- **Pins** are deliberate shortcuts to work. Give each pin the same weight:
  tool, object or task name, distinguishing context and an optional preview.
  A route diagram, price trend or item image should help identify the target.
  Keep the text usable with previews off, missing or stale. Manage pins here;
  allow removing the last pin. Wrap the grid or switch to compact rows.
- **Recent activity** is one reverse-chronological list. Show a tool icon,
  task name, useful context, tool label and relative time. Filter by available
  tool with **All tools** as the reset. This filter affects only activity.
  Workspace search covers visible pins and activity. Keep the pilot's
  choices intact when clearing search. Avoid repeating the rail as a grid.
- **Resume** the named task: a route with endpoints, orders with item, region
  and side, a conversation, or a fit with its pilot. If only recent tool
  visits are available, name the tools honestly. Do not imply object history
  or persistence that the data cannot provide.

## Empty and unavailable states

For a first visit, show available tools with equally weighted names and short
descriptions. Give the pilot a way to start or pin work where supported.
Omit empty sections that offer no action. For filtered or searched lists,
keep the active controls and a way to clear them visible.

Apply the [tool catalog's availability rules](../../../../../apps/eve-fit-assistant/lib/presentations/multipurpose/workspace/catalog.dart)
to every entry point. Omit gated tools from launchers, search and filters.
If a saved target disappears, avoid a dead link: allow cleanup or recovery
where supported. Never silently open a different object.

## Compact

Keep the established searchable tool list, grouping, recent tools and bottom
destinations. The compact list is the primary launcher. The new desktop feed
does not require changes to that flow.
