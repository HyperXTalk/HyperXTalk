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

#include "prefix.h"

#include "globdefs.h"
#include "filedefs.h"
#include "parsedef.h"
#include "objdefs.h"


#include "object.h"
#include "undolst.h"

#include "field.h"
#include "stack.h"
#include "dispatch.h"
#include "card.h"
#include "objptr.h"
#include "group.h"
#include "sellst.h"
#include "paragraf.h"

#include "globals.h"
#include "exec.h"
#include "osspec.h"
#include "mcerror.h"

MCUndonode::MCUndonode(MCObject *objptr, Ustruct *us)
{
	object = objptr;
	savedata = us;
}

MCUndonode::~MCUndonode()
{
	object->freeundo(savedata);
	switch (savedata->type)
	{
	case UT_DELETE:
		delete object;
		break;
	case UT_DELETE_TEXT:
	case UT_REPLACE_TEXT:
	case UT_TYPE_TEXT:
	case UT_MOVE_TEXT:
		{
			MCParagraph *pgptr = (MCParagraph *)savedata->ud.text.data;
			while (pgptr != NULL)
			{
				MCParagraph *tpgptr = pgptr->remove
				                      (pgptr);
				delete tpgptr;
			}
		}
		break;
	case UT_DELETE_CARD:
		{
			// The card and its controls are the record's to destroy
			MCUndoCard *t_info = savedata->ud.card;
			for (size_t i = 0; i < t_info->controls.size(); i++)
				if (t_info->controls[i] != NULL)
					t_info->controls[i]->scheduledelete();
			delete t_info;
			object->scheduledelete();
		}
		break;
	case UT_REPLACE_CARD:
		delete savedata->ud.card;
		break;
	case UT_DELETE_STACK:
		// The substack is the record's to destroy
		static_cast<MCStack *>(object)->destroydetached();
		break;
	case UT_GROUP:
		delete savedata->ud.group;
		break;
	case UT_UNGROUP:
		delete savedata->ud.group;
		delete object;
		break;
	case UT_PROPERTY:
		{
			MCUndoProperty *t_property = savedata->ud.property;
			MCValueRelease(t_property->name);
			MCValueRelease(t_property->set_name);
			MCValueRelease(t_property->path);
			MCValueRelease(t_property->value);
			delete t_property;
		}
		break;
	default:
		break;
	}
	delete savedata;
}

void MCUndonode::undo()
{
	if (savedata->type == UT_PROPERTY)
		undoproperty();
	else if (savedata->type == UT_GROUP || savedata->type == UT_UNGROUP)
		undogroup();
	else if (savedata->type == UT_DELETE_CARD || savedata->type == UT_REPLACE_CARD)
		undocard();
	else if (savedata->type == UT_DELETE_STACK || savedata->type == UT_REPLACE_STACK)
		undostack();
	else if (savedata->type == UT_LAYER)
		undolayer();
	else
		object->undo(savedata);
}

// Put the control back at the layer it had, and in the card or group it was
// in, noting where it is now so that the move can be made again
void MCUndonode::undolayer()
{
	MCControl *t_control = static_cast<MCControl *>(object);
	if (t_control->getparent() == NULL || !t_control->getopened())
		return;
	MCCard *t_card = t_control->getcard();
	if (t_card == NULL)
		return;

	uint2 t_current = 0;
	t_card->count(CT_LAYER, CT_UNDEFINED, t_control, t_current, True);
	bool t_current_on_card = t_control->getparent()->gettype() == CT_CARD;

	// A control that was on top of the card goes back on top: asked for the
	// layer after a group that is the last thing on the card, relayer would
	// put it below the group.
	uint2 t_total = 0, t_span = 0;
	t_card->count(CT_LAYER, CT_UNDEFINED, NULL, t_total, True);
	t_control->count(CT_LAYER, NULL, t_span);
	uint2 t_target = savedata->ud.layer;
	if (savedata->on_card && t_target + t_span > t_total)
		t_target = MAXUINT2;

	Boolean t_old_grouped = MCrelayergrouped;
	if (savedata->on_card && !t_current_on_card)
	{
		// Out of its group first, onto the top of the card
		MCrelayergrouped = True;
		t_card->relayer(t_control, MAXUINT2);
	}
	MCrelayergrouped = savedata->on_card ? False : True;
	if (t_control->getparent()->gettype() != CT_CARD || t_target != MAXUINT2 || t_current_on_card)
		t_card->relayer(t_control, t_target);
	MCrelayergrouped = t_old_grouped;

	savedata->ud.layer = t_current;
	savedata->on_card = t_current_on_card;
}

// Make the deleted substack a substack of its main stack again, or delete it
// again
void MCUndonode::undostack()
{
	MCStack *t_stack = static_cast<MCStack *>(object);
	if (savedata->type == UT_DELETE_STACK)
	{
		if (t_stack->reattachfromundo(savedata->ud.stack_mode))
			savedata->type = UT_REPLACE_STACK;
		return;
	}

	uint2 t_mode = 0;
	if (t_stack->detachforundo(t_mode))
	{
		savedata->ud.stack_mode = t_mode;
		savedata->type = UT_DELETE_STACK;
	}
}

// Put the deleted card back where it was, or delete it again
void MCUndonode::undocard()
{
	MCCard *t_card = static_cast<MCCard *>(object);
	MCUndoCard *t_info = savedata->ud.card;

	if (savedata->type == UT_DELETE_CARD)
	{
		if (t_card->restorefromundo(t_info->controls, t_info->number))
		{
			t_info->controls.clear();
			savedata->type = UT_REPLACE_CARD;
		}
		return;
	}

	MCStack *t_stack = t_card->getstack();
	if (t_stack == NULL || t_stack->isediting() || t_stack->cardnumber(t_card) == 0 ||
	    t_stack->getcards()->next() == t_stack->getcards())
		return;
	t_info->number = t_stack->cardnumber(t_card);
	t_info->controls.clear();
	if (t_info->created && t_stack->getcurcard() == t_card && t_info->number > 1)
		t_stack->setcard(t_card->prev(), True, False);
	if (t_card->delforundo(t_info->controls))
		savedata->type = UT_DELETE_CARD;
}

// Move a control that is on the card itself to the given layer
static void MCUndoRestoreCardLayer(MCCard *p_card, MCControl *p_control, uint2 p_layer)
{
	if (p_control == NULL || p_control->getparent() != p_card || !p_control->getopened())
		return;

	// A control that was on top goes back on top: asked for the layer after
	// a group that is the last thing on the card, relayer would put it below
	// the group.
	uint2 t_total = 0, t_span = 0;
	p_card->count(CT_LAYER, CT_UNDEFINED, NULL, t_total, True);
	p_control->count(CT_LAYER, NULL, t_span);
	uint2 t_target = p_layer;
	if (t_target + t_span > t_total)
		t_target = MAXUINT2;

	Boolean t_old_grouped = MCrelayergrouped;
	MCrelayergrouped = False;
	p_card->relayer(p_control, t_target);
	MCrelayergrouped = t_old_grouped;
}

// The place of a control among the controls of its parent (a card or a
// group), counting from 0. Unlike a layer, it means the same whether or not
// the group that holds the control is being edited.
uint2 MCUndolist::siblingindex(MCControl *p_control)
{
	MCObject *t_parent = p_control->getparent();
	uint2 t_index = 0;
	if (t_parent == NULL)
		return 0;
	if (t_parent->gettype() == CT_CARD)
	{
		MCObjptr *t_first = static_cast<MCCard *>(t_parent)->getobjptrs();
		MCObjptr *optr = t_first;
		if (optr != NULL)
			do
			{
				if (optr->getref() == p_control)
					return t_index;
				t_index++;
				optr = optr->next();
			}
			while (optr != t_first);
	}
	else if (t_parent->gettype() == CT_GROUP)
	{
		MCControl *t_first = static_cast<MCGroup *>(t_parent)->getcontrols();
		MCControl *cptr = t_first;
		if (cptr != NULL)
			do
			{
				if (cptr == p_control)
					return t_index;
				t_index++;
				cptr = cptr->next();
			}
			while (cptr != t_first);
	}
	return t_index;
}

// Move a control to the given place among the controls of its parent
static void MCUndoMoveToSiblingIndex(MCControl *p_control, uint2 p_index)
{
	if (p_control == NULL || !p_control->getopened())
		return;
	MCObject *t_parent = p_control->getparent();
	if (t_parent == NULL)
		return;

	if (t_parent->gettype() == CT_CARD)
	{
		// The layer the control has when p_index others are below it
		MCCard *t_card = static_cast<MCCard *>(t_parent);
		uint2 t_layer = 1;
		uint2 t_seen = 0;
		MCObjptr *t_first = t_card->getobjptrs();
		MCObjptr *optr = t_first;
		if (optr != NULL)
			do
			{
				MCControl *cptr = optr->getref();
				if (cptr != p_control && cptr != NULL)
				{
					if (t_seen == p_index)
						break;
					uint2 t_span = 0;
					cptr->count(CT_LAYER, NULL, t_span);
					t_layer += t_span;
					t_seen++;
				}
				optr = optr->next();
			}
			while (optr != t_first);
		MCUndoRestoreCardLayer(t_card, p_control, t_layer);
	}
	else if (t_parent->gettype() == CT_GROUP)
	{
		// The control that is to follow it, or none for the end
		MCGroup *t_group = static_cast<MCGroup *>(t_parent);
		MCControl *t_target = NULL;
		uint2 t_seen = 0;
		MCControl *t_first = t_group->getcontrols();
		MCControl *cptr = t_first;
		if (cptr != NULL)
			do
			{
				if (cptr != p_control)
				{
					if (t_seen == p_index)
					{
						t_target = cptr;
						break;
					}
					t_seen++;
				}
				cptr = cptr->next();
			}
			while (cptr != t_first);
		t_group->relayercontrol(p_control, t_target);
	}
}

// Take the group apart if it is together, or make it again of the controls
// it held. Either way the same group object is used, so it keeps its id,
// properties and script. Its parent may be a card or another group, and need not be the
// same kind as when the record was made: while a group is being edited its
// controls are on a card, and they are back in the group afterwards.
void MCUndonode::undogroup()
{
	MCGroup *t_group = static_cast<MCGroup *>(object);
	MCUndoGroup *t_info = savedata->ud.group;

	if (savedata->type == UT_GROUP)
	{
		MCObject *t_parent = t_group->getparent();
		if (t_parent == NULL || !t_group->getopened() ||
		    (t_parent->gettype() != CT_CARD && t_parent->gettype() != CT_GROUP))
			return;

		std::vector<MCObject *> t_controls;
		MCControl *t_list = t_group->getcontrols();
		if (t_list != NULL)
		{
			MCControl *cptr = t_list;
			do
			{
				t_controls.push_back(cptr);
				cptr = cptr->next();
			}
			while (cptr != t_list);
		}

		uint2 t_group_index = MCUndolist::siblingindex(t_group);
		MCStack *t_stack = t_group->getstack();

		if (t_parent->gettype() == CT_CARD)
		{
			// MCStack::ungroup works on the current card
			if (t_stack->getcurcard() != t_parent)
				return;
			t_stack->ungroup(t_group);
			if (t_group->getparent() != t_stack)
				return;

			// MCStack::ungroup keeps the group for the next 'group' command
			// to use. This one belongs to the record now.
			t_group->remove(MCsavegroupptr);
		}
		else
		{
			MCGroup *t_outer = static_cast<MCGroup *>(t_parent);
			MCselected->clear(True);
			for (size_t i = 0; i < t_controls.size(); i++)
			{
				MCControl *cptr = static_cast<MCControl *>(t_controls[i]);
				t_group->removecontrol(cptr, True);
				cptr->setparent(t_outer);
				t_outer->appendcontrol(cptr);
			}
			// Leaves the group closed, with the stack as its parent
			t_outer->removecontrol(t_group, True);
			for (size_t i = 0; i < t_controls.size(); i++)
				MCselected->add(t_controls[i]);
			t_stack->dirtyall();
		}

		// The group is out of the stack until it is made again, and may be
		// destroyed with the record: the stack must not go on finding it by id
		t_stack->uncacheobjectbyid(t_group);

		// The controls are now last in the parent: put each back at the place
		// it had before it was grouped, lowest first.
		if (t_info->layers.size() == t_controls.size())
		{
			std::vector<bool> t_done(t_controls.size(), false);
			for (size_t n = 0; n < t_controls.size(); n++)
			{
				size_t t_lowest = t_controls.size();
				for (size_t i = 0; i < t_controls.size(); i++)
					if (!t_done[i] && (t_lowest == t_controls.size() || t_info->layers[i] < t_info->layers[t_lowest]))
						t_lowest = i;
				t_done[t_lowest] = true;
				MCUndoMoveToSiblingIndex(static_cast<MCControl *>(t_controls[t_lowest]), t_info->layers[t_lowest]);
			}
		}
		t_info->layers.clear();
		t_info->has_group_layer = true;
		t_info->group_layer = t_group_index;

		t_info->controls = t_controls;
		savedata->type = UT_UNGROUP;
		return;
	}

	// Which of the controls can go back into the group: those still alive
	// that share the parent of the first, and the place each has now, for
	// when the group is taken apart again
	MCObject *t_parent = NULL;
	std::vector<MCControl *> t_members;
	std::vector<uint2> t_layers;
	for (size_t i = 0; i < t_info->controls.size(); i++)
	{
		MCControl *cptr = static_cast<MCControl *>(t_info->controls[i]);
		if (cptr == NULL || !cptr->getopened() || cptr->getparent() == NULL)
			continue;
		if (t_parent == NULL)
		{
			t_parent = cptr->getparent();
			if (t_parent->gettype() != CT_CARD && t_parent->gettype() != CT_GROUP)
				return;
		}
		if (cptr->getparent() != t_parent)
			continue;
		t_members.push_back(cptr);
		t_layers.push_back(MCUndolist::siblingindex(cptr));
	}
	if (t_members.empty())
		return;

	MCselected->clear(True);

	MCControl *t_list = NULL;
	for (size_t i = 0; i < t_members.size(); i++)
	{
		if (t_parent->gettype() == CT_CARD)
		{
			static_cast<MCCard *>(t_parent)->removecontrol(t_members[i], False, True);
			t_members[i]->getstack()->removecontrol(t_members[i]);
		}
		else
			static_cast<MCGroup *>(t_parent)->removecontrol(t_members[i], True);
		t_members[i]->appendto(t_list);
	}

	t_group->makegroup(t_list, t_parent);
	// The group is made last in its parent: back to the place it had
	if (t_info->has_group_layer)
		MCUndoMoveToSiblingIndex(t_group, t_info->group_layer);
	MCselected->add(t_group);
	if (t_parent->gettype() == CT_GROUP)
		t_group->getstack()->dirtyall();

	t_info->controls.clear();
	t_info->layers = t_layers;
	savedata->type = UT_GROUP;
}

static bool MCUndoGetProperty(MCObject *p_object, MCUndoProperty *p_property, MCValueRef& r_value)
{
	MCExecContext ctxt(nil, nil, nil);
	MCExecValue t_value;
	bool t_success;
	if (p_property->custom)
		t_success = p_object->getcustomprop(ctxt, p_property->set_name, p_property->name, p_property->path, t_value);
	else
	{
		// The name of an object reads as 'button "OK"' but is set as 'OK'
		Properties t_which = p_property->which;
		if (t_which == P_NAME)
			t_which = P_SHORT_NAME;
		t_success = p_object->getprop(ctxt, p_property->part, t_which, p_property->name, False, t_value);
	}
	if (t_success && !ctxt.HasError())
	{
		MCExecTypeConvertAndReleaseAlways(ctxt, t_value.type, &t_value, kMCExecValueTypeValueRef, &r_value);
		if (!ctxt.HasError() && r_value != nil)
			return true;
	}
	MCeerror->clear();
	return false;
}

// Put the property back as it was, and keep what it was changed to so that
// the same record does the opposite next time.
void MCUndonode::undoproperty()
{
	MCUndoProperty *t_property = savedata->ud.property;

	MCValueRef t_current = nil;
	if (!MCUndoGetProperty(object, t_property, t_current))
		return;

	MCExecContext ctxt(nil, nil, nil);
	MCExecValue t_value;
	t_value.valueref_value = MCValueRetain(t_property->value);
	t_value.type = kMCExecValueTypeValueRef;

	bool t_success;
	if (t_property->custom)
	{
		t_success = object->setcustomprop(ctxt, t_property->set_name, t_property->name, t_property->path, t_value);
		if (t_success)
			object->signallisteners(P_CUSTOM);
	}
	else
		t_success = object->setprop(ctxt, t_property->part, t_property->which, t_property->name, False, t_value);

	if (!t_success || ctxt.HasError())
	{
		MCeerror->clear();
		MCValueRelease(t_current);
		return;
	}

	MCValueRelease(t_property->value);
	t_property->value = t_current;
}

////////////////////////////////////////////////////////////////////////////////

// The most steps kept for undo
static const size_t kMCUndoMaxSteps = 100;

enum
{
	kMCUndoKindObject,
	kMCUndoKindText,
	kMCUndoKindPaint,
	kMCUndoKindAny
};

static int MCUndoKindOfType(Undo_type p_type)
{
	switch (p_type)
	{
	case UT_DELETE_TEXT:
	case UT_REPLACE_TEXT:
	case UT_TYPE_TEXT:
	case UT_MOVE_TEXT:
		return kMCUndoKindText;
	case UT_PAINT:
		return kMCUndoKindPaint;
	default:
		break;
	}
	return kMCUndoKindObject;
}

static int MCUndoKindOfStep(MCUndonode *p_step)
{
	return MCUndoKindOfType(p_step->getdata()->type);
}

MCUndolist::MCUndolist()
{
	m_pending = false;
	m_busy = false;
	m_property_time = 0.0;
}

MCUndolist::~MCUndolist()
{
	freestate();
}

// Deleting a record can delete the object it holds, and that object (and its
// children) then call freeobject(). So a step is always taken out of the
// history before its records are deleted, and loops over the history start
// again after each deletion.
void MCUndolist::freestep(MCUndonode *p_step)
{
	while (p_step != NULL)
	{
		MCUndonode *uptr = p_step->remove(p_step);
		delete uptr;
	}
}

void MCUndolist::freesteps(std::vector<MCUndonode *>& x_steps)
{
	while (!x_steps.empty())
	{
		MCUndonode *t_step = x_steps.back();
		x_steps.pop_back();
		freestep(t_step);
	}
}

// Remove one thing that matches from the history: a whole step of the given
// kind (whose first record is for the object, if one is given), or else a
// single record of the object. Returns false when nothing matches.
bool MCUndolist::freeone(MCObject *p_object, int p_kind, bool p_whole_step)
{
	std::vector<MCUndonode *> *t_stacks[2] = { &m_undo, &m_redo };
	for (int s = 0; s < 2; s++)
	{
		std::vector<MCUndonode *>& t_steps = *t_stacks[s];
		for (size_t i = 0; i < t_steps.size(); i++)
		{
			MCUndonode *t_step = t_steps[i];
			if (p_whole_step)
			{
				int t_kind = MCUndoKindOfStep(t_step);
				if (t_kind == kMCUndoKindObject ||
				    (p_kind != kMCUndoKindAny && t_kind != p_kind) ||
				    (p_object != NULL && t_step->getobject() != p_object))
					continue;
				t_steps.erase(t_steps.begin() + i);
				freestep(t_step);
				return true;
			}

			MCUndonode *uptr = t_step;
			do
			{
				if (uptr->getobject() == p_object)
				{
					// The object is going away by itself, so a record that
					// holds it deleted must not delete it too.
					if (uptr->getdata()->type == UT_DELETE)
						uptr->getdata()->type = UT_REPLACE;
					else if (uptr->getdata()->type == UT_UNGROUP)
						uptr->getdata()->type = UT_GROUP;
					else if (uptr->getdata()->type == UT_DELETE_CARD)
						uptr->getdata()->type = UT_REPLACE_CARD;
					else if (uptr->getdata()->type == UT_DELETE_STACK)
						uptr->getdata()->type = UT_REPLACE_STACK;
					uptr->remove(t_steps[i]);
					if (t_steps[i] == NULL)
						t_steps.erase(t_steps.begin() + i);
					delete uptr;
					return true;
				}
				uptr = uptr->next();
			}
			while (uptr != t_step);
		}
	}
	return false;
}

void MCUndolist::savestate(MCObject *objptr, Ustruct *us)
{
	if (m_busy)
	{
		// A record made while an undo is being applied is not wanted. The
		// object is not the record's to delete, so only its text goes.
		if (MCUndoKindOfType(us->type) == kMCUndoKindText)
		{
			MCParagraph *pgptr = us->ud.text.data;
			while (pgptr != NULL)
			{
				MCParagraph *tpgptr = pgptr->remove(pgptr);
				delete tpgptr;
			}
		}
		delete us;
		return;
	}

	int t_kind = MCUndoKindOfType(us->type);

	// A record of another kind, or for another field or image, never joins
	// the step being recorded.
	if (!m_pending && !m_undo.empty())
	{
		MCUndonode *t_top = m_undo.back();
		if (MCUndoKindOfStep(t_top) != t_kind ||
		    (t_kind != kMCUndoKindObject && t_top->getobject() != objptr))
			m_pending = true;
	}

	MCUndonode *uptr = new (nothrow) MCUndonode(objptr, us);
	if (m_pending || m_undo.empty())
	{
		m_pending = false;
		freesteps(m_redo);
		if (t_kind != kMCUndoKindObject)
			while (freeone(NULL, t_kind, true))
				;
		MCUndonode *t_step = NULL;
		uptr->appendto(t_step);
		m_undo.push_back(t_step);
		while (m_undo.size() > kMCUndoMaxSteps)
		{
			MCUndonode *t_oldest = m_undo.front();
			m_undo.erase(m_undo.begin());
			freestep(t_oldest);
		}
	}
	else
		uptr->appendto(m_undo.back());

	if (MCdefaultstackptr)
		MCdefaultstackptr->getcurcard()->message(MCM_undo_changed);
}

void MCUndolist::savecreated(MCObject *objptr)
{
	if (m_busy)
		return;

	// A control made inside one that this step already made (the parts of a
	// new group, say) goes when that one goes, so it needs no record.
	if (!m_pending && !m_undo.empty())
	{
		for (MCObject *t_owner = objptr->getparent(); t_owner != NULL; t_owner = t_owner->getparent())
		{
			MCUndonode *uptr = m_undo.back();
			do
			{
				if (uptr->getobject() == t_owner &&
				    (uptr->getdata()->type == UT_REPLACE || uptr->getdata()->type == UT_REPLACE_CARD))
					return;
				uptr = uptr->next();
			}
			while (uptr != m_undo.back());
		}
	}

	Ustruct *us = new (nothrow) Ustruct;
	us->type = UT_REPLACE;
	us->ud.layer = 0;
	savestate(objptr, us);
}

static bool MCUndoSameName(MCNameRef p_left, MCNameRef p_right)
{
	if (p_left == nil || p_right == nil)
		return p_left == p_right;
	return MCNameIsEqualToCaseless(p_left, p_right);
}

void MCUndolist::pushproperty(MCObject *objptr, MCUndoProperty *p_property)
{
	bool t_keep;
	t_keep = MCUndoGetProperty(objptr, p_property, p_property->value);

	// A control made in this step (or inside one that was) goes altogether
	// when the step is undone, so how it was set up needs no record.
	if (t_keep && !m_pending && !m_undo.empty())
	{
		for (MCObject *t_owner = objptr; t_keep && t_owner != NULL; t_owner = t_owner->getparent())
		{
			MCUndonode *uptr = m_undo.back();
			do
			{
				if (uptr->getobject() == t_owner &&
				    (uptr->getdata()->type == UT_REPLACE || uptr->getdata()->type == UT_REPLACE_CARD))
				{
					t_keep = false;
					break;
				}
				uptr = uptr->next();
			}
			while (uptr != m_undo.back());
		}
	}

	// Within one step only the first value of a property matters. The same
	// goes for a run of steps that change the same property in quick
	// succession (a slider being dragged, a name being typed): they are one
	// change to undo.
	real8 t_now = MCS_time();
	bool t_run = m_pending && m_redo.empty() && t_now - m_property_time < 1.0;
	if (t_keep && p_property->path == nil && (!m_pending || t_run) && !m_undo.empty())
	{
		MCUndonode *uptr = m_undo.back();
		do
		{
			if (uptr->getobject() == objptr && uptr->getdata()->type == UT_PROPERTY)
			{
				MCUndoProperty *t_other = uptr->getdata()->ud.property;
				if (t_other->custom == p_property->custom &&
				    t_other->which == p_property->which &&
				    t_other->part == p_property->part &&
				    t_other->path == nil &&
				    MCUndoSameName(t_other->name, p_property->name) &&
				    MCUndoSameName(t_other->set_name, p_property->set_name))
				{
					t_keep = false;
					m_property_time = t_now;
					break;
				}
			}
			uptr = uptr->next();
		}
		while (uptr != m_undo.back());
	}

	if (!t_keep)
	{
		MCValueRelease(p_property->name);
		MCValueRelease(p_property->set_name);
		MCValueRelease(p_property->path);
		MCValueRelease(p_property->value);
		delete p_property;
		return;
	}

	Ustruct *us = new (nothrow) Ustruct;
	us->type = UT_PROPERTY;
	us->ud.property = p_property;
	m_property_time = t_now;
	savestate(objptr, us);
}

void MCUndolist::savelayer(MCObject *objptr)
{
	if (!recording(objptr) || objptr->gettype() < CT_GROUP || objptr->getparent() == NULL ||
	    !objptr->getopened())
		return;
	MCControl *t_control = static_cast<MCControl *>(objptr);
	MCCard *t_card = t_control->getcard();
	if (t_card == NULL)
		return;
	uint2 t_layer = 0;
	t_card->count(CT_LAYER, CT_UNDEFINED, t_control, t_layer, True);

	Ustruct *us = new (nothrow) Ustruct;
	us->type = UT_LAYER;
	us->ud.layer = t_layer;
	us->on_card = t_control->getparent()->gettype() == CT_CARD;
	savestate(objptr, us);
}

void MCUndolist::saveproperty(MCObject *objptr, uint32_t p_part, Properties p_which, MCNameRef p_index)
{
	if (!recording(objptr))
		return;
	// A layer cannot be put back just by setting it: which group the control
	// is in matters too.
	if (p_which == P_LAYER)
	{
		savelayer(objptr);
		return;
	}
	MCUndoProperty *t_property = new (nothrow) MCUndoProperty;
	t_property->custom = false;
	t_property->which = p_which;
	t_property->name = p_index != nil ? MCValueRetain(p_index) : nil;
	t_property->set_name = nil;
	t_property->path = nil;
	t_property->part = p_part;
	t_property->value = nil;
	pushproperty(objptr, t_property);
}

void MCUndolist::savecustomproperty(MCObject *objptr, MCNameRef p_set_name, MCNameRef p_name, MCProperListRef p_path)
{
	if (!recording(objptr))
		return;
	MCUndoProperty *t_property = new (nothrow) MCUndoProperty;
	t_property->custom = true;
	t_property->which = P_CUSTOM;
	t_property->name = p_name != nil ? MCValueRetain(p_name) : nil;
	t_property->set_name = p_set_name != nil ? MCValueRetain(p_set_name) : nil;
	t_property->path = p_path != nil ? MCValueRetain(p_path) : nil;
	t_property->part = 0;
	t_property->value = nil;
	pushproperty(objptr, t_property);
}

void MCUndolist::savegrouped(MCObject *p_group, const std::vector<uint2>& p_layers)
{
	if (!recording(p_group))
		return;
	Ustruct *us = new (nothrow) Ustruct;
	us->type = UT_GROUP;
	us->ud.group = new (nothrow) MCUndoGroup;
	us->ud.group->card = NULL;
	us->ud.group->layers = p_layers;
	us->ud.group->has_group_layer = false;
	us->ud.group->group_layer = 0;
	savestate(p_group, us);
}

void MCUndolist::saveungrouped(MCObject *p_group, MCObject *p_card, const std::vector<MCObject *>& p_controls, uint2 p_group_layer)
{
	Ustruct *us = new (nothrow) Ustruct;
	us->type = UT_UNGROUP;
	us->ud.group = new (nothrow) MCUndoGroup;
	us->ud.group->card = p_card;
	us->ud.group->controls = p_controls;
	us->ud.group->has_group_layer = true;
	us->ud.group->group_layer = p_group_layer;
	savestate(p_group, us);
}

bool MCUndolist::deletestack(MCStack *p_stack)
{
	// Only a substack of the stack being recorded
	if (!MCrecordundo || m_busy || !m_record_stack.IsValid())
		return false;
	MCObject *t_parent = p_stack->getparent();
	if (t_parent == NULL || t_parent->gettype() != CT_STACK || MCdispatcher->ismainstack(p_stack) ||
	    !m_record_stack.IsBoundTo(t_parent))
		return false;

	uint2 t_mode = 0;
	if (!p_stack->detachforundo(t_mode))
		return false;

	Ustruct *us = new (nothrow) Ustruct;
	us->type = UT_DELETE_STACK;
	us->ud.stack_mode = t_mode;
	savestate(p_stack, us);
	return true;
}

void MCUndolist::savecreatedstack(MCStack *p_stack, MCStack *p_mainstack)
{
	if (!MCrecordundo || m_busy || !m_record_stack.IsValid() || !m_record_stack.IsBoundTo(p_mainstack))
		return;
	Ustruct *us = new (nothrow) Ustruct;
	us->type = UT_REPLACE_STACK;
	us->ud.stack_mode = 0;
	savestate(p_stack, us);
}

void MCUndolist::freesubstacksof(MCStack *p_mainstack)
{
	std::vector<MCUndonode *> *t_stacks[2] = { &m_undo, &m_redo };
	bool t_found = true;
	while (t_found)
	{
		t_found = false;
		for (int s = 0; s < 2 && !t_found; s++)
			for (size_t i = 0; i < t_stacks[s]->size() && !t_found; i++)
			{
				MCUndonode *t_step = (*t_stacks[s])[i];
				MCUndonode *uptr = t_step;
				do
				{
					if (uptr->getdata()->type == UT_DELETE_STACK &&
					    uptr->getobject()->getparent() == p_mainstack)
					{
						// Deleting a step can delete objects, which come back
						// here: take the step out first, then start again.
						t_stacks[s]->erase(t_stacks[s]->begin() + i);
						while (t_step != NULL)
						{
							MCUndonode *t_node = t_step->remove(t_step);
							delete t_node;
						}
						m_pending = true;
						t_found = true;
						break;
					}
					uptr = uptr->next();
				}
				while (uptr != t_step);
			}
	}
}

void MCUndolist::savecreatedcard(MCCard *p_card)
{
	if (!recording(p_card))
		return;
	MCUndoCard *t_info = new (nothrow) MCUndoCard;
	t_info->number = 0;
	t_info->created = true;
	Ustruct *us = new (nothrow) Ustruct;
	us->type = UT_REPLACE_CARD;
	us->ud.card = t_info;
	savestate(p_card, us);
}

bool MCUndolist::deletecard(MCCard *p_card)
{
	// The only card of a stack is replaced by a new one when it is deleted,
	// and a group being edited borrows the stack's cards: neither is kept.
	MCStack *t_stack = p_card->getstack();
	if (!recording(p_card) || t_stack->isediting() || t_stack->cardnumber(p_card) == 0 ||
	    t_stack->getcards()->next() == t_stack->getcards())
		return false;

	MCUndoCard *t_info = new (nothrow) MCUndoCard;
	t_info->number = t_stack->cardnumber(p_card);
	t_info->created = false;
	if (!p_card->delforundo(t_info->controls))
	{
		delete t_info;
		return false;
	}

	Ustruct *us = new (nothrow) Ustruct;
	us->type = UT_DELETE_CARD;
	us->ud.card = t_info;
	savestate(p_card, us);
	return true;
}

void MCUndolist::setrecordstack(MCStack *p_stack)
{
	m_record_stack = p_stack;
}

bool MCUndolist::recording(MCObject *objptr)
{
	if (!MCrecordundo || m_busy || !m_record_stack.IsValid())
		return false;
	MCStack *t_stack = objptr->getstack();
	return m_record_stack.IsBoundTo(t_stack);
}

void MCUndolist::begin()
{
	m_pending = true;
}

void MCUndolist::dropstate()
{
	if (m_busy || m_pending || m_undo.empty())
		return;
	MCUndonode *t_step = m_undo.back();
	m_undo.pop_back();
	m_pending = true;
	freestep(t_step);
}

void MCUndolist::freestate()
{
	m_pending = true;
	freesteps(m_undo);
	freesteps(m_redo);
}

// The object is being destroyed: no group record may go on pointing at it
void MCUndolist::forgetingroups(MCObject *objptr)
{
	std::vector<MCUndonode *> *t_stacks[2] = { &m_undo, &m_redo };
	for (int s = 0; s < 2; s++)
		for (size_t i = 0; i < t_stacks[s]->size(); i++)
		{
			MCUndonode *t_step = (*t_stacks[s])[i];
			MCUndonode *uptr = t_step;
			do
			{
				Ustruct *us = uptr->getdata();
				if (us->type == UT_GROUP || us->type == UT_UNGROUP)
				{
					MCUndoGroup *t_info = us->ud.group;
					if (t_info->card == objptr)
						t_info->card = NULL;
					for (size_t j = 0; j < t_info->controls.size(); j++)
						if (t_info->controls[j] == objptr)
							t_info->controls[j] = NULL;
				}
				uptr = uptr->next();
			}
			while (uptr != t_step);
		}
}

void MCUndolist::freeobject(MCObject *objptr)
{
	if (m_undo.empty() && m_redo.empty())
		return;
	forgetingroups(objptr);
	while (freeone(objptr, kMCUndoKindAny, false))
		m_pending = true;
}

void MCUndolist::freetext(MCObject *objptr)
{
	while (freeone(objptr, kMCUndoKindText, true))
		m_pending = true;
}

void MCUndolist::freetransient()
{
	while (freeone(NULL, kMCUndoKindAny, true))
		;
	m_pending = true;
}

MCObject *MCUndolist::getobject()
{
	if (m_pending || m_undo.empty())
		return NULL;
	return m_undo.back()->getobject();
}

Ustruct *MCUndolist::getstate()
{
	if (m_pending || m_undo.empty())
		return NULL;
	return m_undo.back()->getdata();
}

// Each record turns itself into its own opposite when it is applied, so a
// step is undone and redone the same way: apply its records in reverse order
// and move it to the other stack.
Boolean MCUndolist::apply(std::vector<MCUndonode *>& x_from, std::vector<MCUndonode *>& x_to)
{
	if (m_busy || x_from.empty())
		return False;

	m_pending = true;

	MCUndonode *t_step = x_from.back();
	x_from.pop_back();

	MCUndonode *t_new_step = NULL;
	m_busy = true;
	while (t_step != NULL)
	{
		// The latest record is at the end of the step, and is applied first.
		// The step that results is in the order its records were applied,
		// so that applying it again, from its end, goes the other way.
		MCUndonode *t_current = t_step->prev();
		t_current->remove(t_step);

		t_current->undo();
		t_current->appendto(t_new_step);
	}
	m_busy = false;

	x_to.push_back(t_new_step);
	return True;
}

Boolean MCUndolist::undo()
{
	return apply(m_undo, m_redo);
}

Boolean MCUndolist::redo()
{
	return apply(m_redo, m_undo);
}
