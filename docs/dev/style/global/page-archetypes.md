# Page archetypes

Choose by the user's main task, not by the number of columns. Apply
[page composition](./page-composition.md) to every pattern.

| Task | Pattern | What stays in view on wide layouts |
| --- | --- | --- |
| Find or choose an object | [Explorer](#explorer) | Scope and result controls |
| Understand one object | [Inspector](#inspector) | Identity, overview and active perspective |
| Manipulate interacting parts | [Workbench](#workbench) | Working state and feedback |
| Read in sequence | [Document](#document) | Reading and return navigation |

## Explorer

**Scope → results → action.** The scope says which collection the user is
browsing. It can be a category tree, a market group or a restricted set of
eligible items. Selecting a branch changes the results, not the tool identity.

```text
Wide                                      Compact
Tool                        Search        Back   Tool
+-----------+ +----------------------+    Search
| Scope     | | Path            Sort |    Scope / path    Sort
|-----------| | Filters              |    Filters
| Tree    ↕ | |----------------------|    --------------------
|           | | Results            ↕ |    Results            ↕
+-----------+ +----------------------+
```

- On wide layouts, keep the selected scope visible beside the results.
  Scrolling the results leaves the tree in place. Expanding a branch and
  selecting a scope are distinct actions.
- On compact layouts, replace the tree with a selector or successive lists.
  Keep the current scope and a way to change it available from results.
- Search belongs to the tool. Show which scope and filters apply to the
  displayed rows. Returning from a result restores the originating collection
  and row, including a search result.
- The final action varies. The [item database](../func/app/item-database.md)
  opens an Inspector, market discovery opens orders, and a ship picker passes
  the chosen hull to fit creation. Selection mode does not need a new layout.

## Inspector

**Identity → overview + examination.** The overview answers “What is this?”
Examination answers “What do I want to know or adjust?” A perspective is one
view of the same object. Opening a different object is a navigation step.

```text
Wide                                      Constrained wide
Object identity                           Object identity
+----------+ +--------+---------------+   +----------+ +------------------+
| Overview | | Views  | Active view   |   | Overview | | View A | View B  |
|----------| |        |---------------|   |----------| |------------------|
| Facts  ↕ | | A      | Content     ↕ |   | Facts  ↕ | | Active content ↕ |
|          | | B      |               |   |          | |                  |
+----------+ +--------+---------------+   +----------+ +------------------+
```

The rail and active view share **one examination panel** with an internal
divider. There are two regions, even when three columns are visible. Switching
views leaves the overview in place. Each long view remembers its own position.

Choose the simplest composition supported by the available content:

| Examination content | Wide | Compact |
| --- | --- | --- |
| Multiple perspectives | Overview beside rail and active view; move rail to tabs when constrained | Overview first in the same tab strip as the perspectives |
| One perspective | Overview beside the content, no rail | Overview followed by content in one scroll surface |
| None | Overview uses the available frame | Overview alone |

If there is no useful overview, give examination the available width. Omit
empty regions and redundant one-entry selectors. A meaningful empty state
such as an effect chain with no tracked modifiers still explains the object.

```text
Compact: multiple perspectives       Compact: one perspective
Back   Object                        Back   Object
Overview | View A | View B           Overview
--------------------------           Facts
Selected content         ↕           Examination            ↕
```

Keep the selected perspective by identity as the layout changes. When compact
Overview becomes a persistent wide region, show the last available examination
view beside it. Returning to compact restores Overview unless the user chose
another view. See [item detail](../func/app/item-detail.md) and
[attribute detail](../func/app/attribute-detail.md).

## Workbench

Use when editing one part changes feedback elsewhere, as in fitting. Keep
the active work and its consequences available together on wide layouts.
On compact layouts, switching regions must preserve unfinished work.
The arrangement depends on the editing task.

## Document

Use when reading order carries meaning, as in a manual or release notes.
Keep one continuous scroll surface at both sizes. On wide layouts, constrain
the reading width rather than splitting the text into independent panes.
