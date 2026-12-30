# Multi-level undo and redo for objects

Moving, resizing and deleting controls with the Pointer tool are now
remembered as a history of up to 100 steps instead of a single one. Each
**undo** takes back the action before, and the **redo** command (which was
reserved and did nothing) puts back a step that was undone. Shift-Command-Z
(Shift-Control-Z on Windows and Linux) redoes.

The history is no longer lost when text is typed or set in a field, or when
another tool is chosen.

Using **undo** twice in succession no longer makes the second undo reverse
the first: use **redo** for that.

## Undoable changes made by script

The new **recordUndo** property makes changes that a script makes to the
objects of the default stack undoable. Everything done between setting it
to true and setting it to false is one step. While it is true, these are
recorded: property and custom property changes, creating, cloning, pasting
and deleting controls, grouping and ungrouping, layer changes, creating
and deleting cards, and creating and deleting substacks. A deleted control,
card or substack is kept by the history and comes back whole.

The new read-only **canUndo** and **canRedo** properties report whether
there is anything to undo or redo.

## In the IDE

The Edit menu has a Redo item, and Undo and Redo are disabled when there is
nothing to undo or redo. Creating, duplicating, pasting and deleting
controls, property changes made in the inspector, Group and Ungroup, Align,
Distribute, Equalize and Nudge, Send to Back, Bring to Front, Move Forward
and Move Backward, New Card, Duplicate Card and Delete Card, and New
Substack and Delete Substack can all be undone and redone.
