# Page archetypes

Pick a layout by asking what the pilot needs to keep in view. An Explorer
can contain an Inspector. Either can use a supporting pane. The names describe
tasks; the [desktop shell](./desktop.md) and [scroll rules](./page-composition.md)
apply throughout.

| Task | Starting layout | What stays accessible |
| --- | --- | --- |
| Resume work or scan updates | [Feed](#feed) | Scope and the next actionable item |
| Choose and inspect an object | [Explorer](#explorer) with list-detail | Results and selected object |
| Understand one object | [Inspector](#inspector) | Identity, reference facts and active view |
| Manipulate related parts | [Workbench](#workbench) with a supporting pane | Work and its consequences |
| Read in sequence | [Document](#document) | Reading position and return path |

## Feed

Give the feed one reading order and one main scroll position. A short grid
can precede a list when they serve different purposes: user-selected pins
and chronological activity in [Workspace](../func/app/workspace.md). In
Community, keep optional help links beside the discussion stream when useful.
Move the links behind an action before narrowing the posts too far.

## Explorer

**Scope → results → selection.** A category, market group or eligibility
rule limits the collection. Selecting a row can show a detail, return a
choice to a caller or open a related tool.

```text
Room for list and detail             Constrained
Collection        Selected object    Collection  →  Selected object
Filters           Summary            Filters        Back to results
Rows              Tabs               Rows           Summary and tabs
```

Give the collection and detail independent scroll positions. A deep tree
can sit beside the results if it earns its space. When opening a detail,
collapse the tree to a path and scope selector first. Keep the active filter
visible and preserve expansion state. A picker can finish on selection.
See [Item database](../func/app/item-database.md).

## Inspector

Give the object one identity with its classification and actions. Put the
facts needed for comparison near the name. Use a compact metric strip when
appropriate. Let the data below wrap into groups as space permits.

Use horizontal tabs for multiple views of the same object. Preserve the
position of each long view. A reference summary can remain beside the
active view when both need independent reading. A single view needs no tab
strip. Omit empty regions. On compact screens an overview can become the
first tab or lead the content.

Changing from Traits to Attributes keeps the same object. Opening an
attribute is an inspection with a return path. See
[Item detail](../func/app/item-detail.md) and
[Attribute detail](../func/app/attribute-detail.md).

## Workbench

Let the work occupy the flexible area. Attach the feedback needed to make
the next decision: resource usage while fitting, a jump list beside a map,
or the attached fit near a message draft. A supporting pane can collapse
to a selector or open on demand. Keep edits, selection and results intact.

## Document

Use a continuous reading surface for manuals and release notes. Center and
limit the text width. Add a table of contents when it aids navigation. Keep
the return path and current section available on smaller windows.
