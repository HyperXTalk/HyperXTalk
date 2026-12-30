/* Copyright (C) 2003-2015 LiveCode Ltd.

This file is part of LiveCode.

LiveCode is free software; you can redistribute it and/or modify it under
the terms of the GNU General Public License v3 as published by the Free
Software Foundation.

LiveCode is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or
FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
for more details.

You should have received a copy of the GNU General Public License
along with LiveCode.  If not see <http://www.gnu.org/licenses/>.  */

//
// List and stack of undos
//
#ifndef	UNDOLIST_H
#define	UNDOLIST_H

#include <vector>

#include "dllst.h"
#include "object.h"

enum Undo_type {
    UT_MOVE,
    UT_SIZE,
    UT_DELETE,
    UT_REPLACE,
    UT_DELETE_TEXT,
    UT_REPLACE_TEXT,
    UT_TYPE_TEXT,
	UT_MOVE_TEXT,
    UT_PAINT,
    UT_PROPERTY,
    // The record's group holds its controls on a card
    UT_GROUP,
    // The record's group has been taken apart and is kept by the record
    UT_UNGROUP,
    // The record's card has been deleted and is kept by the record
    UT_DELETE_CARD,
    // The record's card is on its stack
    UT_REPLACE_CARD,
    // The record's substack has been deleted and is kept by the record
    UT_DELETE_STACK,
    // The record's substack is one of its main stack's substacks
    UT_REPLACE_STACK,
    // The control has been moved to another layer: ud.layer and on_card say
    // where it was
    UT_LAYER
};

struct DTstruct
{
	uint4 index;
	uint4 old_index;
	Boolean newline;
	uint4 newchars;
	MCParagraph *data;
};

// A property of an object as it was before a script changed it
struct MCUndoProperty
{
	// A custom property (set_name and name), or a built-in one (which and name
	// as its array index, if it has one)
	bool custom;
	Properties which;
	MCNameRef name;
	MCNameRef set_name;
	MCProperListRef path;
	uint32_t part;
	MCValueRef value;
};

// What is needed to put a group back together, or take it apart again
// What is needed to put a group back together, or take it apart again. These
// are plain pointers, not handles, because a control that is deleted and then
// brought back by undo is the same object with a new handle. An object that
// is destroyed is taken out by MCUndolist::freeobject.
struct MCUndoGroup
{
	MCObject *card;
	// A control that has been destroyed since is nil
	std::vector<MCObject *> controls;
	// The place each control had among the controls of its parent when it
	// was not in the group (one per control, or none), and the place of the
	// group when together: see MCUndolist::siblingindex
	std::vector<uint2> layers;
	bool has_group_layer;
	uint2 group_layer;
};

class MCCard;
class MCStack;
class MCControl;

// What is needed to put a deleted card back: where it was among the cards of
// its stack and, for each of its object pointers in order, the control (nil
// for a shared group, which stays on the stack).
struct MCUndoCard
{
	uint2 number;
	std::vector<MCControl *> controls;
	// The record is of the card being made: taking it away again goes back
	// to the card before it, where the user was.
	bool created;
};

struct Ustruct
{
	Undo_type type;
	union {
		MCRectangle rect;
		MCPoint deltas;
		uint2 layer;
		DTstruct text;
		MCUndoProperty *property;
		MCUndoGroup *group;
		MCUndoCard *card;
		// For a substack: the mode it was open in, 0 if it was closed
		uint2 stack_mode;
	} ud;
	// For UT_DELETE: the control was on the card itself, not in a group. Once
	// deleted its owner no longer says which, and its layer alone cannot.
	bool on_card;
};

class MCUndonode : public MCDLlist
{
	MCObject *object;
	Ustruct *savedata;
public:
	MCUndonode(MCObject *objptr, Ustruct *data);
	~MCUndonode();
	void undo();
	void undoproperty();
	void undogroup();
	void undocard();
	void undostack();
	void undolayer();
	MCObject *getobject()
	{
		return object;
	}
	Ustruct *getdata()
	{
		return savedata;
	}
	MCUndonode *next()
	{
		return (MCUndonode *)MCDLlist::next();
	}
	MCUndonode *prev()
	{
		return (MCUndonode *)MCDLlist::prev();
	}
	void totop(MCUndonode *&list)
	{
		MCDLlist::totop((MCDLlist *&)list);
	}
	void insertto(MCUndonode *&list)
	{
		MCDLlist::insertto((MCDLlist *&)list);
	}
	void appendto(MCUndonode *&list)
	{
		MCDLlist::appendto((MCDLlist *&)list);
	}
	void append(MCUndonode *node)
	{
		MCDLlist::append((MCDLlist *)node);
	}
	void splitat(MCUndonode *node)
	{
		MCDLlist::splitat((MCDLlist *)node) ;
	}
	MCUndonode *remove
	(MCUndonode *&list)
	{
		return (MCUndonode *)MCDLlist::remove
			       ((MCDLlist *&)list);
	}
};

// The undo history. Each step is the list of records saved for one user
// action (for instance one record per control when a selection is moved).
// Steps taken back by 'undo' move to the redo stack until a new action is
// recorded.
//
// Steps that move, resize or delete controls stay valid whatever happens in
// between, so any number of them is kept (up to kMCUndoMaxSteps). Text and
// paint records are only valid while nothing else touches the field or image,
// so only the latest step of each of those two kinds is kept, as before.
class MCUndolist
{
	std::vector<MCUndonode *> m_undo;
	std::vector<MCUndonode *> m_redo;
	// The stack whose controls are recorded while the recordUndo is on
	MCObjectHandle m_record_stack;
	// The next record saved starts a new step
	bool m_pending;
	// When the latest property record was saved or merged
	real8 m_property_time;
	// An undo or redo is being applied
	bool m_busy;

	static void freestep(MCUndonode *p_step);
	bool freeone(MCObject *p_object, int p_kind, bool p_whole_step);
	void pushproperty(MCObject *objptr, MCUndoProperty *p_property);
	void forgetingroups(MCObject *objptr);
	void freesteps(std::vector<MCUndonode *>& x_steps);
	Boolean apply(std::vector<MCUndonode *>& x_from, std::vector<MCUndonode *>& x_to);
public:
	MCUndolist();
	~MCUndolist();
	void savestate(MCObject *objptr, Ustruct *data);
	// Record that a control has just been made: undoing it deletes the control
	void savecreated(MCObject *objptr);
	// Call before a script sets a property of an object: if the object is
	// being recorded, the value the property has now is saved
	void saveproperty(MCObject *objptr, uint32_t p_part, Properties p_which, MCNameRef p_index);
	void savecustomproperty(MCObject *objptr, MCNameRef p_set_name, MCNameRef p_name, MCProperListRef p_path);
	// Record that controls have just been made into the given group, or that
	// the group has just been taken apart (the record then keeps the group)
	static uint2 siblingindex(MCControl *p_control);
	void savegrouped(MCObject *p_group, const std::vector<uint2>& p_layers);
	void saveungrouped(MCObject *p_group, MCObject *p_card, const std::vector<MCObject *>& p_controls, uint2 p_group_layer);
	// Delete the card, keeping it for undo. False if it cannot be deleted
	// that way, in which case nothing has been done.
	bool deletecard(MCCard *p_card);
	// Record where the control is in the layers of its card, before it is
	// moved to another layer
	void savelayer(MCObject *objptr);
	// Delete the substack, keeping it for undo. False if it cannot be
	// deleted that way, in which case nothing has been done.
	bool deletestack(MCStack *p_stack);
	// Record that the new, never saved, stack has just become a substack
	void savecreatedstack(MCStack *p_stack, MCStack *p_mainstack);
	// The main stack is about to be deleted: substacks of it that are kept
	// by the history go first
	void freesubstacksof(MCStack *p_mainstack);
	// Record that the card has just been added to its stack
	void savecreatedcard(MCCard *p_card);
	// While the recordUndo is on, controls made or deleted by script on one
	// stack are recorded: the default stack at the time it was turned on. A
	// script that makes a control often sets off others that build controls
	// of their own elsewhere, which must not become part of the step.
	void setrecordstack(MCStack *p_stack);
	bool recording(MCObject *objptr);
	// The current step is complete: the next record saved starts another
	void begin();
	// Forget the step being recorded, if it is the latest
	void dropstate();
	// Forget everything
	void freestate();
	// Forget every record of the given object
	void freeobject(MCObject *objptr);
	// Forget the text steps of the given field
	void freetext(MCObject *objptr);
	// Forget all text and paint steps
	void freetransient();
	MCObject *getobject();
	Ustruct *getstate();
	Boolean undo();
	Boolean redo();
	bool canundo() const { return !m_undo.empty(); }
	bool canredo() const { return !m_redo.empty(); }
};
#endif
