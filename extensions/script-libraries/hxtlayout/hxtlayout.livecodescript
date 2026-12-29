script "com.hyperxtalk.library.hxtlayout"
/*
hxtLayout: automatic layout for groups and cards.

A group (or a card) becomes a layout by setting one property. It then places
the controls it holds, in layer order, and places them again whenever the
window is resized or a setting changes.

The library is loaded with the IDE, where nothing has to be started:

   set the layout of group "toolbar" to "row"
   set the layoutSpacing of group "toolbar" to 8
   set the layoutWidth of field "search" to "fill"

Settings of the container (a group or a card):

   layout          row      side by side, left to right
                   column   one under the other
                   wrap     side by side, starting a new line when the
                            line is full
                   none or empty: not a layout
   layoutSpacing   the gap between controls: a number, "across,down", or
                   "auto" to spread the controls over the space there is
                   (default 8)
   layoutPadding   the space kept free inside the edges: a number,
                   "across,down" or "left,top,right,bottom" (default 10,
                   and 0 for a layout inside another layout)
   layoutAlign     where the controls sit when there is room to spare:
                   topLeft, top, topRight, left, center, right, bottomLeft,
                   bottom or bottomRight (default topLeft)
   layoutRules     settings that only apply to some window widths, one
                   rule to a line (see below)

Settings of any control inside a layout, one for each direction:

   layoutWidth     fixed    keep the width it has
   layoutHeight    a number that many pixels
                   fit      as wide (tall) as its contents need
                   fill     take the room that is left; several controls
                            share it equally, or by weight: "fill 2"
                   Default: fixed for a control, fit for a group that is
                   itself a layout.
   layoutMinWidth, layoutMaxWidth, layoutMinHeight, layoutMaxHeight
                   limits, in pixels; empty for none
   layoutIgnore    true to leave the control where it is (a backdrop, say).
                   A layout group that is left out and fits what it holds
                   is not locked, so that it can be moved by hand

Invisible controls take no room. The order is the layer order.

Layouts nest: a layout group inside a layout group is placed by its owner
and then places its own controls. A layout group that is not inside another
layout keeps its top left corner; "fill" there means from edge to edge of
the card. A card with a layout always covers the whole window.

layoutRules. One rule to a line, "below <width>:" or "above <width>:"
followed by settings separated by semicolons. The width is the window's.
The settings replace the object's own while the rule applies:

   set the layoutRules of group "main" to "below 600: layout=column; layoutSpacing=4"

Commands:

   layoutRefresh [pObject]
         place everything on the card of pObject (default: this card) again.
         Needed only after changes the library is not told about: text that
         changed, controls made, deleted, shown or hidden, or settings made
         with messages locked.

   layoutGroupControls pControls, [pKind]
         turn controls that are already arranged by hand into a layout.
         pControls is a list of control references, one to a line, all with
         the same owner. They are put in a new group; their order, the gap
         and the alignment are taken from where they are now. pKind is row,
         column or wrap; when empty it is worked out too. The new group's
         long id is left in the result.

   layoutSelection [pKind]
         the same for the selected controls.

Messages handled (and passed): resizeStack, preOpenCard, resizeControl and
moveControl. A stack that handles resizeStack itself must pass it or call
layoutRefresh. Dragging a control inside a layout with the pointer tool
moves it to that place in the order.

Setting many properties: each one lays the card out again. To set a lot at
once, lock messages, set them, unlock messages and call layoutRefresh.
*/

# Loaded as a script library extension, the stack puts itself in the
# message path, as the other script libraries do.
on extensionInitialize
   if the target is not me then pass extensionInitialize
   joinMessagePath
   if the environment contains "development" then
      set the _ideoverride of me to true
   end if
end extensionInitialize

on extensionFinalize
   local tLibrary
   if the target is not me then pass extensionFinalize
   put the long id of this me into tLibrary
   if tLibrary is among the lines of the backScripts then
      remove the script of tLibrary from back
   end if
end extensionFinalize

/**

Title: Layout

Author: Stam Kapetanakis

Type: library

Version: 0.1.0

Description:
Automatic layout for groups and cards. A group or a card whose layout
property is row, column or wrap places the controls it holds, in layer
order, and places them again when the window is resized or a setting
changes. Each control says how wide and tall it is with its layoutWidth
and layoutHeight: fixed, a number of pixels, fit or fill. The settings are
custom properties, and the inspector's Layout tab edits them.

Name: layout

Type: property

Syntax: set the layout of <object> to <kind>

Summary: Makes a group or a card place the controls it holds

Associations: com.hyperxtalk.library.hxtlayout

Parameters:
object: A group or a card.
kind (enum): How the controls are placed.

- "row": side by side, from left to right
- "column": one under the other
- "wrap": side by side, starting a new line when the line is full
- "none": not a layout (the same as empty)

Example:
set the layout of group "toolbar" to "row"

Example:
set the layout of this card to "column"

Description:
A group or a card with a <layout> places its controls in layer order, and
places them again when the window is resized or a setting changes.
Invisible controls take no room.

Layouts nest. A layout group that is not inside another layout keeps its
top left corner, and is locked so that it keeps the size the layout gives
it. A card with a layout covers the whole window.

References: layoutSpacing (property), layoutPadding (property), layoutAlign (property), layoutWidth (property), layoutRules (property)

Name: layoutSpacing

Type: property

Syntax: set the layoutSpacing of <object> to <gap>

Summary: The gap between the controls of a layout

Associations: com.hyperxtalk.library.hxtlayout

Parameters:
object: A group or a card that is a layout.
gap: A number of pixels, two numbers "across,down", or "auto" to share the spare room out between the controls. 8 when empty.

Example:
set the layoutSpacing of group "toolbar" to 12

Example:
set the layoutSpacing of group "toolbar" to "auto"

References: layout (property), layoutPadding (property)

Name: layoutPadding

Type: property

Syntax: set the layoutPadding of <object> to <padding>

Summary: The space a layout keeps free inside its edges

Associations: com.hyperxtalk.library.hxtlayout

Parameters:
object: A group or a card that is a layout.
padding: One number, two numbers "across,down" or four "left,top,right,bottom", in pixels.

Example:
set the layoutPadding of this card to 20

Description:
When empty the padding is 10, and 0 for a layout inside another layout, so
that what it holds lines up with its neighbours. Set it to 0 for none.

References: layout (property), layoutSpacing (property)

Name: layoutAlign

Type: property

Syntax: set the layoutAlign of <object> to <place>

Summary: Where the controls of a layout sit when there is room to spare

Associations: com.hyperxtalk.library.hxtlayout

Parameters:
object: A group or a card that is a layout.
place (enum): One of topLeft, top, topRight, left, center, right, bottomLeft, bottom and bottomRight. topLeft when empty.

Example:
set the layoutAlign of group "buttons" to "right"

References: layout (property)

Name: layoutWidth

Type: property

Syntax: set the layoutWidth of <control> to <size>

Summary: How wide a control is in its layout

Synonyms: layoutHeight

Associations: com.hyperxtalk.library.hxtlayout

Parameters:
control: A control inside a layout, or a layout group.
size: One of the following.

- "fixed": the width it has
- a number: that many pixels
- "fit": as wide as its contents need
- "fill": the room that is left. Several controls share it equally, or by weight: "fill 2" takes twice as much as "fill"

Example:
set the layoutWidth of field "search" to "fill"

Example:
set the layoutHeight of group "list" to "fill 2"

Description:
<layoutHeight> is the same for the height. When empty a control is fixed,
and a group that is itself a layout fits what it holds.

A control that fills is never squeezed to nothing: where there is no room
to share it keeps its <layoutMinWidth>, or without one a size of its own.
For a layout group that is not inside another layout, fill means from edge
to edge of the card.

A control the layout resizes is sent resizeControl.

References: layoutMinWidth (property), layoutIgnore (property), layout (property)

Name: layoutMinWidth

Type: property

Syntax: set the layoutMinWidth of <control> to <pixels>

Summary: The least width a layout gives a control

Synonyms: layoutMaxWidth, layoutMinHeight, layoutMaxHeight

Associations: com.hyperxtalk.library.hxtlayout

Parameters:
control: A control inside a layout, or a layout group.
pixels: A number of pixels; empty for no limit.

Example:
set the layoutMinWidth of field "search" to 120
set the layoutMaxWidth of field "search" to 400

Description:
<layoutMaxWidth> is the most, and <layoutMinHeight> and <layoutMaxHeight>
are the same for the height.

References: layoutWidth (property)

Name: layoutIgnore

Type: property

Syntax: set the layoutIgnore of <control> to {true | false}

Summary: Leaves a control out of the layout it is in

Associations: com.hyperxtalk.library.hxtlayout

Parameters:
control: A control inside a layout.

Example:
set the layoutIgnore of graphic "backdrop" to true

Description:
A control that is left out takes no room in the layout and stays where it
is put. A layout group that is left out still places its own controls; if
it fits what it holds it is not locked, so that it can be moved by hand.

References: layout (property), layoutDropped (command)

Name: layoutRules

Type: property

Syntax: set the layoutRules of <object> to <rules>

Summary: Settings that apply to some window widths only

Associations: com.hyperxtalk.library.hxtlayout

Parameters:
object: A layout, or a control inside one.
rules: One rule to a line: "below" or "above" and a width in pixels, a colon, then settings as name=value separated by semicolons.

Example:
set the layoutRules of group "main" to "below 600: layout=column; layoutSpacing=4"

Description:
The width is the window's. "below 600" is a window narrower than 600
pixels, "above 600" is 600 or more. While a rule applies its settings
replace the object's own; of two rules that apply, the later line wins.

The Narrow, Medium and Wide buttons of the inspector's Layout tab edit the
rules "below 480", "below 768" and "below 1024".

Give a control a number as its <layoutWidth>, not "fixed", if a rule
changes it, so that it has a size to go back to.

References: layout (property), layoutWidth (property)

*/

local sJoined

private command joinMessagePath
   local tLibrary
   if sJoined is true then exit joinMessagePath
   put true into sJoined
   put the long id of this me into tLibrary
   if the short name of tLibrary is among the lines of the stacksInUse then exit joinMessagePath
   if tLibrary is among the lines of the backScripts then exit joinMessagePath
   insert the script of tLibrary into back
end joinMessagePath

constant kProps = "layout,layoutSpacing,layoutPadding,layoutAlign,layoutWidth,layoutHeight,layoutMinWidth,layoutMaxWidth,layoutMinHeight,layoutMaxHeight,layoutIgnore,layoutRules"

local sSettings   -- for one pass: long id -> the settings in force
local sMeasured   -- for one pass: sizes already worked out
local sCardW      -- for one pass: the width rules are tested against
local sBusy
local sResized    -- for one pass: the controls whose size was changed

constant kDefaultPadding = 10
constant kOwnWidth = 40
constant kOwnHeight = 20

/**
Summary: The version of the layout library

Syntax: layoutVersion()

Returns: The version as a string, such as "0.1.0".

Example:
put layoutVersion() into field "about"

Description:
Use it to check that the library is loaded and which version it is.
*/
function layoutVersion
   return "0.1.0"
end layoutVersion

-- ---------------------------------------------------------------------------
-- Properties

setProp layout pValue
   storeSetting "layout", pValue
end layout

setProp layoutSpacing pValue
   storeSetting "layoutSpacing", pValue
end layoutSpacing

setProp layoutPadding pValue
   storeSetting "layoutPadding", pValue
end layoutPadding

setProp layoutAlign pValue
   storeSetting "layoutAlign", pValue
end layoutAlign

setProp layoutWidth pValue
   storeSetting "layoutWidth", pValue
end layoutWidth

setProp layoutHeight pValue
   storeSetting "layoutHeight", pValue
end layoutHeight

setProp layoutMinWidth pValue
   storeSetting "layoutMinWidth", pValue
end layoutMinWidth

setProp layoutMaxWidth pValue
   storeSetting "layoutMaxWidth", pValue
end layoutMaxWidth

setProp layoutMinHeight pValue
   storeSetting "layoutMinHeight", pValue
end layoutMinHeight

setProp layoutMaxHeight pValue
   storeSetting "layoutMaxHeight", pValue
end layoutMaxHeight

setProp layoutIgnore pValue
   storeSetting "layoutIgnore", pValue
end layoutIgnore

setProp layoutRules pValue
   storeSetting "layoutRules", pValue
end layoutRules

-- The settings are plain custom properties of the object, so they are saved
-- with the stack and can be set with messages locked.
private command storeSetting pName, pValue
   local tTarget, tWas
   put the long id of the target into tTarget
   if word 1 of tTarget is "stack" then throw "hxtLayout: set the" && pName && "of a card, a group or a control, not of a stack"
   put checked(pName, pValue) into pValue
   put the lockMessages into tWas
   lock messages
   set the pName of tTarget to pValue
   set the lockMessages to tWas
   layoutRefresh tTarget
end storeSetting

private function checked pName, pValue
   local tItem, tDummy
   put word 1 to -1 of pValue into pValue
   switch pName
      case "layout"
         if pValue is "none" then put empty into pValue
         if pValue is not empty and pValue is not among the items of "row,column,wrap" then
            throw "hxtLayout: the layout must be row, column, wrap or none"
         end if
         break
      case "layoutSpacing"
         if the number of items of pValue > 2 then throw "hxtLayout: the layoutSpacing must be a number, 'across,down' or auto"
         repeat for each item tItem in pValue
            if word 1 to -1 of tItem is "auto" then next repeat
            if tItem is not a number or tItem < 0 then throw "hxtLayout: the layoutSpacing must be a number, 'across,down' or auto"
         end repeat
         break
      case "layoutPadding"
         if the number of items of pValue is not among the items of "0,1,2,4" then
            throw "hxtLayout: the layoutPadding must be one, two or four numbers"
         end if
         repeat for each item tItem in pValue
            if tItem is not a number or tItem < 0 then throw "hxtLayout: the layoutPadding must be one, two or four numbers"
         end repeat
         break
      case "layoutAlign"
         if pValue is "centre" then put "center" into pValue
         if pValue is not empty and pValue is not among the items of "topLeft,top,topRight,left,center,right,bottomLeft,bottom,bottomRight" then
            throw "hxtLayout: the layoutAlign must be topLeft, top, topRight, left, center, right, bottomLeft, bottom or bottomRight"
         end if
         break
      case "layoutWidth"
      case "layoutHeight"
         if pValue is empty then break
         if pValue is a number and pValue >= 0 then break
         if word 1 of pValue is not among the items of "fixed,fit,fill" or the number of words of pValue > 2 then
            throw "hxtLayout: the" && pName && "must be fixed, fit, fill or a number of pixels"
         end if
         if the number of words of pValue is 2 then
            if word 1 of pValue is not "fill" or word 2 of pValue is not a number or word 2 of pValue <= 0 then
               throw "hxtLayout: only fill takes a weight, as in 'fill 2'"
            end if
         end if
         break
      case "layoutMinWidth"
      case "layoutMaxWidth"
      case "layoutMinHeight"
      case "layoutMaxHeight"
         if pValue is not empty then
            if pValue is not a number or pValue < 0 then throw "hxtLayout: the" && pName && "must be a number or empty"
         end if
         break
      case "layoutIgnore"
         if pValue is not empty and pValue is not a boolean then throw "hxtLayout: the layoutIgnore must be true or false"
         break
      case "layoutRules"
         applyRules tDummy, pValue, true
         break
   end switch
   return pValue
end checked

-- Reads the rules; with pCheckOnly it only throws on one it cannot read,
-- otherwise the settings of the rules that apply are put into pSettings.
private command applyRules @pSettings, pRules, pCheckOnly
   local tLine, tColon, tHead, tLimit, tBody, tPair, tEq, tName, tValue, tApplies
   repeat for each line tLine in pRules
      if word 1 of tLine is empty then next repeat
      put offset(":", tLine) into tColon
      put char 1 to tColon - 1 of tLine into tHead
      put word 2 of tHead into tLimit
      if tColon is 0 or word 1 of tHead is not among the items of "below,above" or tLimit is not a number or the number of words of tHead is not 2 then
         throw "hxtLayout: a layoutRules line reads like 'below 600: layout=column; layoutSpacing=4'"
      end if
      put false into tApplies
      if not pCheckOnly then
         if word 1 of tHead is "below" then
            put (sCardW < tLimit) into tApplies
         else
            put (sCardW >= tLimit) into tApplies
         end if
      end if
      put char tColon + 1 to -1 of tLine into tBody
      replace ";" with return in tBody
      repeat for each line tPair in tBody
         if word 1 of tPair is empty then next repeat
         put offset("=", tPair) into tEq
         if tEq is 0 then throw "hxtLayout: a layoutRules line reads like 'below 600: layout=column; layoutSpacing=4'"
         put char 1 to tEq - 1 of tPair into tName
         put word 1 of tName into tName
         put char tEq + 1 to -1 of tPair into tValue
         put word 1 to -1 of tValue into tValue
         if tName is "layoutRules" or tName is not among the items of kProps then
            throw "hxtLayout: layoutRules cannot set '" & tName & "'"
         end if
         put checked(tName, tValue) into tValue
         if tApplies then put tValue into pSettings[tName]
      end repeat
   end repeat
end applyRules

-- ---------------------------------------------------------------------------
-- Reading the settings

private function setting pObj, pName
   local tAll, tOut, tName
   if sSettings[pObj] is not an array then
      put the customProperties of pObj into tAll
      repeat for each item tName in kProps
         put tAll[tName] into tOut[tName]
      end repeat
      if tAll["layoutRules"] is not empty then applyRules tOut, tAll["layoutRules"], false
      put tOut into sSettings[pObj]
   end if
   return sSettings[pObj][pName]
end setting

private function isContainer pObj
   if word 1 of pObj is not among the items of "group,card" then return false
   return setting(pObj, "layout") is among the items of "row,column,wrap"
end isContainer

-- fixed, fit, or fill with its weight
private function modeOf pObj, pAxis
   local tValue
   put setting(pObj, "layout" & pAxis) into tValue
   if tValue is empty then
      if isContainer(pObj) then return "fit"
      return "fixed"
   end if
   if word 1 of tValue is "fill" and word 2 of tValue is empty then return "fill 1"
   return tValue
end modeOf

-- The size of a control that neither fits nor fills: the number given as
-- its layoutWidth / layoutHeight, or else the size it has.
private function fixedSize pObj, pAxis, pMode
   if pMode is a number then return pMode
   if pAxis is "Width" then return the width of pObj
   return the height of pObj
end fixedSize

private function clampSize pObj, pAxis, pValue
   local tMin, tMax
   put setting(pObj, "layoutMin" & pAxis) into tMin
   put setting(pObj, "layoutMax" & pAxis) into tMax
   if tMax is not empty and pValue > tMax then put tMax into pValue
   if tMin is not empty and pValue < tMin then put tMin into pValue
   return round(pValue)
end clampSize

-- left,top,right,bottom
-- true for a layout that is a control of another layout
private function nested pObj
   if word 1 of pObj is not "group" then return false
   return isContainer(the long id of the owner of pObj)
end nested

private function paddingOf pObj
   local tValue
   put setting(pObj, "layoutPadding") into tValue
   switch the number of items of tValue
      case 0
         -- not set: a layout inside another layout has none, so that what
         -- it holds lines up with its neighbours; any other keeps its
         -- controls off the edges
         put 0 into tValue
         if not nested(pObj) then put kDefaultPadding into tValue
         return tValue & comma & tValue & comma & tValue & comma & tValue
      case 1
         return tValue & comma & tValue & comma & tValue & comma & tValue
      case 2
         return tValue & comma & tValue
   end switch
   return tValue
end paddingOf

-- across,down,spread: spread is true for "auto"
private function spacingOf pObj
   local tValue, tAcross, tDown, tSpread
   put setting(pObj, "layoutSpacing") into tValue
   if tValue is empty then put 8 into tValue
   put word 1 to -1 of item 1 of tValue into tAcross
   put tAcross into tDown
   if the number of items of tValue > 1 then put word 1 to -1 of item 2 of tValue into tDown
   put false into tSpread
   if setting(pObj, "layout") is "column" then
      if tDown is "auto" then
         put true into tSpread
         put 0 into tDown
      end if
      if tAcross is "auto" then
         put 0 into tAcross
      end if
   else
      if tAcross is "auto" then
         put true into tSpread
         put 0 into tAcross
      end if
      if tDown is "auto" then put 8 into tDown
   end if
   return tAcross & comma & tDown & comma & tSpread
end spacingOf

-- left|center|right , top|center|bottom
private function alignOf pObj
   local tValue, tAcross, tDown
   put setting(pObj, "layoutAlign") into tValue
   if tValue is empty then put "topLeft" into tValue
   put "center" into tAcross
   put "center" into tDown
   if tValue contains "left" then put "left" into tAcross
   if tValue contains "right" then put "right" into tAcross
   if tValue contains "top" then put "top" into tDown
   if tValue contains "bottom" then put "bottom" into tDown
   return tAcross & comma & tDown
end alignOf

-- Every control directly inside pOwner (a card or a group), in layer order.
private function childrenOf pOwner
   local tList, tID, tKid, i
   if word 1 of pOwner is "group" then
      repeat for each line tID in the childControlIDs of pOwner
         put the long id of control id tID of pOwner & return after tList
      end repeat
   else
      repeat with i = 1 to the number of controls of pOwner
         put the long id of control i of pOwner into tKid
         if the long id of the owner of tKid is pOwner then put tKid & return after tList
      end repeat
   end if
   delete the last char of tList
   return tList
end childrenOf

-- The controls a layout places.
private function kidsOf pContainer
   local tList, tKid
   repeat for each line tKid in childrenOf(pContainer)
      if not the visible of tKid then next repeat
      if setting(tKid, "layoutIgnore") is true then next repeat
      put tKid & return after tList
   end repeat
   delete the last char of tList
   return tList
end kidsOf

-- ---------------------------------------------------------------------------
-- Measuring

private function formattedSize pObj, pAxis
   local tSize
   try
      if pAxis is "Width" then
         put the formattedWidth of pObj into tSize
      else
         put the formattedHeight of pObj into tSize
      end if
   catch tSize
      put 0 into tSize
   end try
   if tSize is not a number or tSize <= 0 then
      if pAxis is "Width" then
         put the width of pObj into tSize
      else
         put the height of pObj into tSize
      end if
   end if
   return tSize
end formattedSize

-- The size a "fill" control starts from when it has no minimum of its own,
-- so that it is never squeezed to nothing where there is no room to share:
-- a layout what it holds needs, a button its label, a graphic nothing (it
-- is the usual spacer), and anything else a small fixed size, since what a
-- field or a group of some other kind needs cannot be told from outside.
private function ownSize pObj, pAxis
   if isContainer(pObj) then
      if pAxis is "Width" then return item 1 of measure(pObj, empty)
      return item 2 of measure(pObj, empty)
   end if
   switch word 1 of pObj
      case "button"
         return formattedSize(pObj, pAxis)
      case "graphic"
         return 0
   end switch
   if pAxis is "Width" then return kOwnWidth
   return kOwnHeight
end ownSize

-- The width a "fit" control wants, never more than pAvailable (if given).
private function fitWidth pObj, pAvailable
   local tWidth
   if isContainer(pObj) then
      put item 1 of measure(pObj, empty) into tWidth
   else
      put formattedSize(pObj, "Width") into tWidth
   end if
   if pAvailable is not empty and tWidth > pAvailable then put pAvailable into tWidth
   return tWidth
end fitWidth

-- The height a "fit" control wants once it is pWidth wide.
private function fitHeight pObj, pWidth
   if isContainer(pObj) then return item 2 of measure(pObj, pWidth)
   -- text that wraps is as tall as its width makes it
   if word 1 of pObj is "field" and the width of pObj is not pWidth then set the width of pObj to pWidth
   return formattedSize(pObj, "Height")
end fitHeight

-- The size of a layout with its padding, when it may be pOuterWidth wide
-- (empty: as wide as it likes).
private function measure pContainer, pOuterWidth
   local tKey, tPad, tInner, tPlan, tSize
   put pContainer & "|" & pOuterWidth into tKey
   if sMeasured[tKey] is empty then
      put paddingOf(pContainer) into tPad
      put empty into tInner
      if pOuterWidth is not empty then put max(0, pOuterWidth - item 1 of tPad - item 3 of tPad) into tInner
      put planOf(pContainer, tInner, empty) into tPlan
      put (tPlan["w"] + item 1 of tPad + item 3 of tPad) & comma & (tPlan["h"] + item 2 of tPad + item 4 of tPad) into tSize
      put tSize into sMeasured[tKey]
   end if
   return sMeasured[tKey]
end measure

-- ---------------------------------------------------------------------------
-- Planning: where each control of one layout goes, measured from the top
-- left of the space inside the padding. pInnerW / pInnerH empty: no limit.
-- Returns ["n"], ["w"], ["h"] and for each control [i]["obj"], x, y, w, h.

private function planOf pContainer, pInnerW, pInnerH
   local tKids
   put kidsOf(pContainer) into tKids
   if setting(pContainer, "layout") is "column" then return planColumn(pContainer, tKids, pInnerW, pInnerH)
   return planFlow(pContainer, tKids, pInnerW, pInnerH, setting(pContainer, "layout") is "wrap")
end planOf

-- Give the room that is left (pLeft) to the controls that grow, by weight,
-- stopping each at its maximum.
private command shareOut @pPlan, pFirst, pLast, pKey, pAxis, @pLeft
   local tCapped, tTotal, tPool, tWanted, tNew, tHitCap, tLastGrower, tFloor, tKept, i
   -- A control whose share would come to less than its own size keeps that
   -- size and takes no share; the others share what is then left.
   repeat pLast - pFirst + 1 times
      put 0 into tTotal
      repeat with i = pFirst to pLast
         if pPlan[i]["grow" & pKey] > 0 then add pPlan[i]["grow" & pKey] to tTotal
      end repeat
      if tTotal is 0 then exit repeat
      put false into tKept
      repeat with i = pFirst to pLast
         put pPlan[i]["floor" & pKey] into tFloor
         if pPlan[i]["grow" & pKey] > 0 and tFloor is not empty then
            if pPlan[i][pKey] + max(0, pLeft) * pPlan[i]["grow" & pKey] / tTotal < tFloor then
               put clampSize(pPlan[i]["obj"], pAxis, tFloor) into tNew
               subtract tNew - pPlan[i][pKey] from pLeft
               put tNew into pPlan[i][pKey]
               put 0 into pPlan[i]["grow" & pKey]
               put true into tKept
               exit repeat
            end if
         end if
      end repeat
      if not tKept then exit repeat
   end repeat
   repeat pLast - pFirst + 1 times
      put 0 into tTotal
      repeat with i = pFirst to pLast
         if pPlan[i]["grow" & pKey] > 0 and not (tCapped[i] is true) then add pPlan[i]["grow" & pKey] to tTotal
      end repeat
      if tTotal is 0 or pLeft < 1 then exit repeat
      put pLeft into tPool
      put false into tHitCap
      repeat with i = pFirst to pLast
         if pPlan[i]["grow" & pKey] > 0 and not (tCapped[i] is true) then
            put pPlan[i][pKey] + trunc(tPool * pPlan[i]["grow" & pKey] / tTotal) into tWanted
            put clampSize(pPlan[i]["obj"], pAxis, tWanted) into tNew
            if tNew < tWanted then
               put true into tCapped[i]
               put true into tHitCap
            else
               put i into tLastGrower
            end if
            subtract tNew - pPlan[i][pKey] from pLeft
            put tNew into pPlan[i][pKey]
         end if
      end repeat
      if not tHitCap then exit repeat
   end repeat
   -- the odd pixels lost to rounding go to the last control that grew
   if pLeft >= 1 and tLastGrower is not empty and not (tCapped[tLastGrower] is true) then
      add trunc(pLeft) to pPlan[tLastGrower][pKey]
      put 0 into pLeft
   end if
end shareOut

-- Where nothing was shared out (a layout that fits its contents has no
-- room left over), a "fill" control still gets its own size.
private command keepOwnSize @pPlan, pFirst, pLast, pKey, pAxis
   local tFloor, i
   repeat with i = pFirst to pLast
      put pPlan[i]["floor" & pKey] into tFloor
      if tFloor is empty then next repeat
      if pPlan[i][pKey] < tFloor then put clampSize(pPlan[i]["obj"], pAxis, tFloor) into pPlan[i][pKey]
   end repeat
end keepOwnSize

-- row and wrap
private function planFlow pContainer, pKids, pInnerW, pInnerH, pWrap
   local tPlan, tSpacing, tGapAcross, tGapDown, tSpread, tAlign, tAcross, tDown
   local tKid, tMode, tBase, tCount, i
   local tLines, tLineCount, tFirst, tLast, tLineW, tLine
   local tSum, tLeft, tGap, tX, tY, tLineH, tStretch, tHeight, tWidest, tShift
   local tHeld, tOnLine, tOnFirstLine, tGrowSum, tGrowers, tMissing
   put spacingOf(pContainer) into tSpacing
   put item 1 of tSpacing into tGapAcross
   put item 2 of tSpacing into tGapDown
   put item 3 of tSpacing into tSpread
   put alignOf(pContainer) into tAlign
   put item 1 of tAlign into tAcross
   put item 2 of tAlign into tDown

   -- the width each control starts from
   put 0 into i
   repeat for each line tKid in pKids
      add 1 to i
      put tKid into tPlan[i]["obj"]
      put modeOf(tKid, "Width") into tMode
      switch word 1 of tMode
         case "fill"
            put setting(tKid, "layoutMinWidth") into tBase
            if tBase is empty then
               if pWrap then
                  put max(100, ownSize(tKid, "Width")) into tBase
               else
                  put 0 into tBase
                  put ownSize(tKid, "Width") into tPlan[i]["floorw"]
               end if
            end if
            put word 2 of tMode into tPlan[i]["groww"]
            break
         case "fit"
            put fitWidth(tKid, pInnerW) into tBase
            break
         default
            put fixedSize(tKid, "Width", tMode) into tBase
      end switch
      put clampSize(tKid, "Width", tBase) into tPlan[i]["w"]
   end repeat
   put i into tCount
   put tCount into tPlan["n"]

   -- which controls go on which line
   put 0 into tLineCount
   if tCount > 0 then
      put 1 into tFirst
      put 0 into tLineW
      repeat with i = 1 to tCount
         if pWrap and pInnerW is not empty and i > tFirst then
            if tLineW + tGapAcross + tPlan[i]["w"] > pInnerW then
               add 1 to tLineCount
               put tFirst & comma & (i - 1) into tLines[tLineCount]
               put i into tFirst
               put 0 into tLineW
            end if
         end if
         if i > tFirst then add tGapAcross to tLineW
         add tPlan[i]["w"] to tLineW
      end repeat
      add 1 to tLineCount
      put tFirst & comma & tCount into tLines[tLineCount]
   end if

   put 0 into tY
   put 0 into tWidest
   repeat with tLine = 1 to tLineCount
      put item 1 of tLines[tLine] into tFirst
      put item 2 of tLines[tLine] into tLast

      -- widths: share out what is left of the line
      put 0 into tLeft
      if pInnerW is not empty then
         put 0 into tSum
         repeat with i = tFirst to tLast
            add tPlan[i]["w"] to tSum
         end repeat
         put pInnerW - tSum - tGapAcross * (tLast - tFirst) into tLeft
         -- A line of a wrap with fewer controls than the first line (the
         -- last one, usually) shares its room as if the missing ones were
         -- there, so its controls come out as wide as those above them.
         put 0 into tHeld
         put tLast - tFirst + 1 into tOnLine
         if pWrap and tLine > 1 and tOnLine < tOnFirstLine then
            put 0 into tGrowSum
            put 0 into tGrowers
            repeat with i = tFirst to tLast
               if tPlan[i]["groww"] > 0 then
                  add tPlan[i]["groww"] to tGrowSum
                  add 1 to tGrowers
               end if
            end repeat
            if tGrowers > 0 then
               put tOnFirstLine - tOnLine into tMissing
               put tMissing * (tSum / tOnLine + tGapAcross) into tHeld
               if tLeft - tHeld > 0 then
                  add (tLeft - tHeld) * tMissing / (tMissing + tGrowers) to tHeld
               end if
               put min(tHeld, max(0, tLeft)) into tHeld
               subtract tHeld from tLeft
            end if
         end if
         shareOut tPlan, tFirst, tLast, "w", "Width", tLeft
         add tHeld to tLeft
      end if
      keepOwnSize tPlan, tFirst, tLast, "w", "Width"
      if tLine is 1 then put tLast - tFirst + 1 into tOnFirstLine
      put tGapAcross into tGap
      put 0 into tX
      if tLeft > 0 then
         if tSpread and tLast > tFirst then
            put tGapAcross + tLeft / (tLast - tFirst) into tGap
         else if tAcross is "center" then
            put tLeft div 2 into tX
         else if tAcross is "right" then
            put tLeft into tX
         end if
      end if

      -- heights, now that the widths are known
      put 0 into tLineH
      put empty into tStretch
      repeat with i = tFirst to tLast
         put tPlan[i]["obj"] into tKid
         put modeOf(tKid, "Height") into tMode
         switch word 1 of tMode
            case "fill"
               put setting(tKid, "layoutMinHeight") into tHeight
               if tHeight is empty then put ownSize(tKid, "Height") into tHeight
               put true into tStretch[i]
               break
            case "fit"
               put fitHeight(tKid, tPlan[i]["w"]) into tHeight
               break
            default
               put fixedSize(tKid, "Height", tMode) into tHeight
         end switch
         put clampSize(tKid, "Height", tHeight) into tPlan[i]["h"]
         put max(tLineH, tPlan[i]["h"]) into tLineH
      end repeat
      -- a row is as tall as its container
      if not pWrap and pInnerH is not empty then put pInnerH into tLineH

      repeat with i = tFirst to tLast
         if tStretch[i] is true then put clampSize(tPlan[i]["obj"], "Height", tLineH) into tPlan[i]["h"]
         put round(tX) into tPlan[i]["x"]
         if tDown is "top" then
            put tY into tPlan[i]["y"]
         else if tDown is "bottom" then
            put tY + tLineH - tPlan[i]["h"] into tPlan[i]["y"]
         else
            put tY + (tLineH - tPlan[i]["h"]) div 2 into tPlan[i]["y"]
         end if
         put max(tWidest, round(tX) + tPlan[i]["w"]) into tWidest
         add tPlan[i]["w"] + tGap to tX
      end repeat
      add tLineH to tY
      if tLine < tLineCount then add tGapDown to tY
   end repeat

   -- the lines of a wrap sit together, placed by the alignment
   if pWrap and pInnerH is not empty and tY < pInnerH and tDown is not "top" then
      put pInnerH - tY into tShift
      if tDown is "center" then put tShift div 2 into tShift
      repeat with i = 1 to tCount
         add tShift to tPlan[i]["y"]
      end repeat
   end if
   put tWidest into tPlan["w"]
   put tY into tPlan["h"]
   return tPlan
end planFlow

private function planColumn pContainer, pKids, pInnerW, pInnerH
   local tPlan, tSpacing, tGapDown, tSpread, tAlign, tAcross, tDown
   local tKid, tMode, tWidth, tHeight, tStretch, tColumnW, tCount, i
   local tSum, tLeft, tGap, tY, tWidest
   put spacingOf(pContainer) into tSpacing
   put item 2 of tSpacing into tGapDown
   put item 3 of tSpacing into tSpread
   put alignOf(pContainer) into tAlign
   put item 1 of tAlign into tAcross
   put item 2 of tAlign into tDown

   -- widths first: the heights of wrapped text depend on them
   put 0 into i
   put 0 into tColumnW
   repeat for each line tKid in pKids
      add 1 to i
      put tKid into tPlan[i]["obj"]
      put modeOf(tKid, "Width") into tMode
      switch word 1 of tMode
         case "fill"
            put setting(tKid, "layoutMinWidth") into tWidth
            if tWidth is empty then put ownSize(tKid, "Width") into tWidth
            put true into tStretch[i]
            break
         case "fit"
            put fitWidth(tKid, pInnerW) into tWidth
            break
         default
            put fixedSize(tKid, "Width", tMode) into tWidth
      end switch
      put clampSize(tKid, "Width", tWidth) into tPlan[i]["w"]
      put max(tColumnW, tPlan[i]["w"]) into tColumnW
   end repeat
   put i into tCount
   put tCount into tPlan["n"]
   if pInnerW is not empty then put pInnerW into tColumnW

   put 0 into tSum
   put 0 into tWidest
   repeat with i = 1 to tCount
      put tPlan[i]["obj"] into tKid
      if tStretch[i] is true then put clampSize(tKid, "Width", tColumnW) into tPlan[i]["w"]
      put max(tWidest, tPlan[i]["w"]) into tWidest
      put modeOf(tKid, "Height") into tMode
      switch word 1 of tMode
         case "fill"
            put setting(tKid, "layoutMinHeight") into tHeight
            if tHeight is empty then
               put 0 into tHeight
               put ownSize(tKid, "Height") into tPlan[i]["floorh"]
            end if
            put word 2 of tMode into tPlan[i]["growh"]
            break
         case "fit"
            put fitHeight(tKid, tPlan[i]["w"]) into tHeight
            break
         default
            put fixedSize(tKid, "Height", tMode) into tHeight
      end switch
      put clampSize(tKid, "Height", tHeight) into tPlan[i]["h"]
      add tPlan[i]["h"] to tSum
   end repeat

   put 0 into tLeft
   if pInnerH is not empty and tCount > 0 then
      put pInnerH - tSum - tGapDown * (tCount - 1) into tLeft
      shareOut tPlan, 1, tCount, "h", "Height", tLeft
   end if
   keepOwnSize tPlan, 1, tCount, "h", "Height"
   put tGapDown into tGap
   put 0 into tY
   if tLeft > 0 then
      if tSpread and tCount > 1 then
         put tGapDown + tLeft / (tCount - 1) into tGap
      else if tDown is "center" then
         put tLeft div 2 into tY
      else if tDown is "bottom" then
         put tLeft into tY
      end if
   end if

   repeat with i = 1 to tCount
      put round(tY) into tPlan[i]["y"]
      if tAcross is "left" then
         put 0 into tPlan[i]["x"]
      else if tAcross is "right" then
         put tColumnW - tPlan[i]["w"] into tPlan[i]["x"]
      else
         put (tColumnW - tPlan[i]["w"]) div 2 into tPlan[i]["x"]
      end if
      put round(tY) + tPlan[i]["h"] into tPlan["h"]
      add tPlan[i]["h"] + tGap to tY
   end repeat
   if tCount is 0 then put 0 into tPlan["h"]
   put tWidest into tPlan["w"]
   return tPlan
end planColumn

-- ---------------------------------------------------------------------------
-- Arranging

private command placeControl pObj, pRect
   local tOld
   put the rect of pObj into tOld
   if tOld is pRect then exit placeControl
   if (item 3 of tOld - item 1 of tOld) is (item 3 of pRect - item 1 of pRect) and \
         (item 4 of tOld - item 2 of tOld) is (item 4 of pRect - item 2 of pRect) then
      -- only moved: a group takes its controls with it
      set the topLeft of pObj to item 1 to 2 of pRect
   else
      set the rect of pObj to pRect
      put pObj & return after sResized
   end if
end placeControl

-- A control that was given another size is sent resizeControl, as it is
-- when the user resizes it, so that one made of parts (a date field, a
-- group with its own resizeControl handler) can lay itself out again.
private command tellResized pList
   local tObj
   repeat for each line tObj in pList
      if tObj is empty then next repeat
      if not exists(tObj) then next repeat
      try
         dispatch "resizeControl" to tObj
      end try
   end repeat
end tellResized

-- Give a layout its rect and place what it holds.
private command arrange pContainer, pRect
   local tPad, tLeft, tTop, tPlan, tKid, tX, tY, i
   put paddingOf(pContainer) into tPad
   if word 1 of pContainer is "group" then
      if leftLoose(pContainer) then
         -- left out of the layout it is in, to be placed by hand: it is
         -- not locked, and its margins keep the padding around its controls
         if the margins of pContainer is not tPad then set the margins of pContainer to tPad
         if the lockLoc of pContainer then
            set the lockLoc of pContainer to false
         end if
      else if not the lockLoc of pContainer then
         -- a group that is not locked resizes itself around its controls
         set the lockLoc of pContainer to true
      end if
      placeControl pContainer, pRect
   end if
   put item 1 of pRect + item 1 of tPad into tLeft
   put item 2 of pRect + item 2 of tPad into tTop
   put planOf(pContainer, max(0, item 3 of pRect - item 3 of tPad - tLeft), max(0, item 4 of pRect - item 4 of tPad - tTop)) into tPlan
   repeat with i = 1 to tPlan["n"]
      put tPlan[i]["obj"] into tKid
      put tLeft + tPlan[i]["x"] into tX
      put tTop + tPlan[i]["y"] into tY
      if isContainer(tKid) then
         arrange tKid, tX & comma & tY & comma & (tX + tPlan[i]["w"]) & comma & (tY + tPlan[i]["h"])
      else
         placeControl tKid, tX & comma & tY & comma & (tX + tPlan[i]["w"]) & comma & (tY + tPlan[i]["h"])
      end if
   end repeat
   arrangeLeftOut pContainer
end arrange

-- true for a layout group that is left out of the layout around it and
-- fits what it holds: it can be left unlocked, because a group that is not
-- locked takes that size by itself.
private function leftLoose pGroup
   if not (setting(pGroup, "layoutIgnore") is true) then return false
   return modeOf(pGroup, "Width") is "fit" and modeOf(pGroup, "Height") is "fit"
end leftLoose

-- A layout that is not inside another one.
private command arrangeRoot pRoot
   local tRect, tOwnerRect, tLeft, tTop, tWidth, tHeight
   if word 1 of pRoot is "card" then
      arrange pRoot, the rect of pRoot
      exit arrangeRoot
   end if
   put the rect of pRoot into tRect
   put the rect of the owner of pRoot into tOwnerRect
   put item 1 of tRect into tLeft
   put item 2 of tRect into tTop
   switch word 1 of modeOf(pRoot, "Width")
      case "fill"
         put item 1 of tOwnerRect into tLeft
         put item 3 of tOwnerRect - tLeft into tWidth
         break
      case "fit"
         put fitWidth(pRoot, max(0, item 3 of tOwnerRect - tLeft)) into tWidth
         break
      default
         put fixedSize(pRoot, "Width", modeOf(pRoot, "Width")) into tWidth
   end switch
   put clampSize(pRoot, "Width", tWidth) into tWidth
   switch word 1 of modeOf(pRoot, "Height")
      case "fill"
         put item 2 of tOwnerRect into tTop
         put item 4 of tOwnerRect - tTop into tHeight
         break
      case "fit"
         put fitHeight(pRoot, tWidth) into tHeight
         break
      default
         put fixedSize(pRoot, "Height", modeOf(pRoot, "Height")) into tHeight
   end switch
   put clampSize(pRoot, "Height", tHeight) into tHeight
   arrange pRoot, tLeft & comma & tTop & comma & (tLeft + tWidth) & comma & (tTop + tHeight)
end arrangeRoot

-- Look inside a card or a plain group for layouts.
private command arrangeRootsIn pOwner
   local tKid
   repeat for each line tKid in childrenOf(pOwner)
      if word 1 of tKid is not "group" then next repeat
      if isContainer(tKid) then
         arrangeRoot tKid
      else
         arrangeRootsIn tKid
      end if
   end repeat
end arrangeRootsIn

-- What is left out of a layout stays where it is, and arranges what it holds.
private command arrangeLeftOut pContainer
   local tKid
   repeat for each line tKid in childrenOf(pContainer)
      if word 1 of tKid is not "group" then next repeat
      if not (setting(tKid, "layoutIgnore") is true) then next repeat
      if isContainer(tKid) then
         arrangeRoot tKid
      else
         arrangeRootsIn tKid
      end if
   end repeat
end arrangeLeftOut

private function cardOf pObj
   repeat while word 1 of pObj is not "card"
      if word 1 of pObj is "stack" then return empty
      put the long id of the owner of pObj into pObj
   end repeat
   return pObj
end cardOf

private command startPass pCard
   put empty into sSettings
   put empty into sMeasured
   put the width of pCard into sCardW
end startPass

/**
Summary: Places the controls of every layout on a card again

Syntax: layoutRefresh [<pObject>]

Parameters:
pObject: A card, or any control or group on it. This card of the defaultStack when empty.

Example:
put "A much longer label" into field "title"
layoutRefresh the long id of field "title"

Example:
lock messages
set the layoutSpacing of group "toolbar" to 4
set the layoutPadding of group "toolbar" to 12
unlock messages
layoutRefresh

Description:
The library places a layout's controls by itself when the window is
resized, when a card opens, when a control is moved or resized and when a
layout property is set. Call <layoutRefresh> after a change it is not told
about: text that changed, controls made, deleted, shown or hidden, or
properties set while messages were locked.

A stack that handles resizeStack or preOpenCard itself must pass the
message, or call <layoutRefresh> there.

References: layout (property), layoutGroupControls (command)
*/
command layoutRefresh pObject
   local tCard, tWas, tError, tResized
   if sBusy is true then exit layoutRefresh
   if pObject is empty then
      put the long id of this card into tCard
   else
      put cardOf(the long id of pObject) into tCard
   end if
   if tCard is empty then exit layoutRefresh
   put true into sBusy
   put empty into sResized
   put the lockMessages into tWas
   lock screen
   lock messages
   try
      startPass tCard
      if isContainer(tCard) then
         arrangeRoot tCard
      else
         arrangeRootsIn tCard
      end if
   catch tError
   end try
   set the lockMessages to tWas
   put sResized into tResized
   put empty into sResized
   put empty into sSettings
   put empty into sMeasured
   -- still busy, so that the resizeControl sent here does not start a pass
   if tError is empty and not tWas then tellResized tResized
   unlock screen
   put false into sBusy
   if tError is not empty then throw tError
end layoutRefresh

-- ---------------------------------------------------------------------------
-- Messages

-- The development environment's own windows are left alone.
private function isOurs pTarget
   local tStack
   put char (offset(" of stack ", pTarget) + 4) to -1 of pTarget into tStack
   if offset(" of stack ", pTarget) is 0 then put pTarget into tStack
   return not (the short name of tStack begins with "rev")
end isOurs

on resizeStack
   local tTarget
   put the long id of the target into tTarget
   if isOurs(tTarget) then layoutRefresh tTarget
   pass resizeStack
end resizeStack

on preOpenCard
   local tTarget
   put the long id of the target into tTarget
   if isOurs(tTarget) then layoutRefresh tTarget
   pass preOpenCard
end preOpenCard

on resizeControl
   local tTarget
   put the long id of the target into tTarget
   if isOurs(tTarget) then layoutRefresh tTarget
   pass resizeControl
end resizeControl

on moveControl
   local tTarget
   put the long id of the target into tTarget
   if isOurs(tTarget) then layoutDropped tTarget
   pass moveControl
end moveControl

-- A control was dragged: if it is in a layout, where it was dropped decides
-- its new place in the order.
/**
Summary: Gives a dragged control its place in the order of its layout

Syntax: layoutDropped <pControl>

Parameters:
pControl: The control that was moved.

Example:
layoutDropped the long id of button "Save"

Description:
The library calls <layoutDropped> itself when a control inside a layout is
moved with the pointer tool: where it was dropped decides its new place in
the order, and the layout is placed again. A control that is left out of
its layout (<layoutIgnore>) stays where it was put.

References: layoutIgnore (property), layoutRefresh (command)
*/
command layoutDropped pControl
   local tOwner, tKind, tKids, tKid, tRect, tX, tY, tGoesBefore, tBefore, tLast, tWas
   put the long id of pControl into pControl
   if word 1 of pControl is among the items of "card,stack" then exit layoutDropped
   put the long id of the owner of pControl into tOwner
   startPass cardOf(tOwner)
   if not isContainer(tOwner) or setting(pControl, "layoutIgnore") is true then exit layoutDropped
   put setting(tOwner, "layout") into tKind
   put kidsOf(tOwner) into tKids
   put item 1 of the loc of pControl into tX
   put item 2 of the loc of pControl into tY
   repeat for each line tKid in tKids
      if tKid is pControl then next repeat
      put tKid into tLast
      put the rect of tKid into tRect
      switch tKind
         case "row"
            put tX < (item 1 of tRect + item 3 of tRect) / 2 into tGoesBefore
            break
         case "column"
            put tY < (item 2 of tRect + item 4 of tRect) / 2 into tGoesBefore
            break
         default
            put tY < item 2 of tRect or (tY <= item 4 of tRect and tX < (item 1 of tRect + item 3 of tRect) / 2) into tGoesBefore
      end switch
      if tGoesBefore then
         put tKid into tBefore
         exit repeat
      end if
   end repeat
   put the lockMessages into tWas
   lock messages
   if tBefore is not empty then
      relayer pControl before tBefore
   else if tLast is not empty then
      relayer pControl after tLast
   end if
   set the lockMessages to tWas
   layoutRefresh tOwner
end layoutDropped

-- ---------------------------------------------------------------------------
-- Making a layout out of controls arranged by hand

/**
Summary: Turns the selected controls into a layout

Syntax: layoutSelection [<pKind>]

Parameters:
pKind: row, column or wrap. Worked out from where the controls are when empty.

The result: The long id of the new group.

Example:
layoutSelection "row"

Description:
The same as <layoutGroupControls> for the selected objects.

References: layoutGroupControls (command)
*/
command layoutSelection pKind
   layoutGroupControls the selectedObjects, pKind
   return the result
end layoutSelection

/**
Summary: Turns controls arranged by hand into a layout

Syntax: layoutGroupControls <pControls> [, <pKind>]

Parameters:
pControls: The controls, one reference to a line. They must all be in the same group or on the same card.
pKind: row, column or wrap. Worked out from where the controls are when empty.

The result: The long id of the new group.

Example:
layoutGroupControls the long id of button "OK" & return & the long id of button "Cancel"
put the result into tButtons
set the layoutAlign of tButtons to "right"

Description:
The controls are put in a new group, which becomes a layout. Their order,
the gap between them and their alignment are taken from where they are, so
that nothing moves. The group is named Row, Column or Wrap.

References: layout (property), layoutSelection (command)
*/
command layoutGroupControls pControls, pKind
   local tList, tControl, tOwner, tRect, tBounds, tCount, tTallest
   local tLowestTop, tHighestBottom, tRightmostLeft, tLeftmostRight
   local tSameTop, tSameBottom, tSameLeft, tSameRight, tFirstRect
   local tSorted, tLine, tGaps, tPrevious, tGap, tAlign, tGroup, tWas, tDefault, tStack
   if pKind is "none" then put empty into pKind
   if pKind is not empty and pKind is not among the items of "row,column,wrap" then throw "hxtLayout: the kind must be row, column or wrap"
   repeat for each line tControl in pControls
      if word 1 of tControl is empty then next repeat
      if not exists(tControl) then throw "hxtLayout: no such control:" && tControl
      put the long id of tControl into tControl
      if word 1 of tControl is among the items of "card,stack" then throw "hxtLayout: only controls can be put in a layout"
      if tOwner is empty then put the long id of the owner of tControl into tOwner
      if the long id of the owner of tControl is not tOwner then throw "hxtLayout: the controls must all be in the same group or on the same card"
      put the rect of tControl into tRect
      add 1 to tCount
      if tCount is 1 then
         put tRect into tBounds
         put tRect into tFirstRect
         put item 2 of tRect into tLowestTop
         put item 4 of tRect into tHighestBottom
         put item 1 of tRect into tRightmostLeft
         put item 3 of tRect into tLeftmostRight
         put true into tSameTop
         put true into tSameBottom
         put true into tSameLeft
         put true into tSameRight
         put 0 into tTallest
      end if
      put min(item 1 of tBounds, item 1 of tRect) into item 1 of tBounds
      put min(item 2 of tBounds, item 2 of tRect) into item 2 of tBounds
      put max(item 3 of tBounds, item 3 of tRect) into item 3 of tBounds
      put max(item 4 of tBounds, item 4 of tRect) into item 4 of tBounds
      put max(tLowestTop, item 2 of tRect) into tLowestTop
      put min(tHighestBottom, item 4 of tRect) into tHighestBottom
      put max(tRightmostLeft, item 1 of tRect) into tRightmostLeft
      put min(tLeftmostRight, item 3 of tRect) into tLeftmostRight
      if item 1 of tRect is not item 1 of tFirstRect then put false into tSameLeft
      if item 2 of tRect is not item 2 of tFirstRect then put false into tSameTop
      if item 3 of tRect is not item 3 of tFirstRect then put false into tSameRight
      if item 4 of tRect is not item 4 of tFirstRect then put false into tSameBottom
      put max(tTallest, item 4 of tRect - item 2 of tRect) into tTallest
      put tControl & return after tList
   end repeat
   if tCount is 0 then throw "hxtLayout: there are no controls to put in a layout"

   -- side by side if one line across passes through them all, one under the
   -- other if one line down does, otherwise lines of them
   if pKind is empty then
      if tLowestTop < tHighestBottom then
         put "row" into pKind
      else if tRightmostLeft < tLeftmostRight then
         put "column" into pKind
      else
         put "wrap" into pKind
      end if
   end if

   -- their order, read from where they are: sort key, left, top, right, bottom, control
   repeat for each line tControl in tList
      put the rect of tControl into tRect
      switch pKind
         case "row"
            put item 1 of tRect into tLine
            break
         case "column"
            put item 2 of tRect into tLine
            break
         default
            -- by line, then from the left
            put ((item 2 of tRect + item 4 of tRect) div 2 - item 2 of tBounds) div max(1, tTallest) * 100000 + item 1 of tRect into tLine
      end switch
      replace comma with tab in tRect
      put tLine & tab & tRect & tab & tControl & return after tSorted
   end repeat
   delete the last char of tSorted
   set the itemDelimiter to tab
   sort lines of tSorted numeric by item 1 of each

   -- the gap: the middle one of the gaps there are now
   repeat for each line tLine in tSorted
      if tPrevious is not empty then
         if pKind is "column" then
            put item 3 of tLine - item 5 of tPrevious into tGap
         else
            put item 2 of tLine - item 4 of tPrevious into tGap
         end if
         if tGap >= 0 then put tGap & return after tGaps
      end if
      put tLine into tPrevious
   end repeat
   put 8 into tGap
   if tGaps is not empty then
      sort lines of tGaps numeric
      put line (the number of lines of tGaps + 1) div 2 of tGaps into tGap
   end if

   switch pKind
      case "row"
         put "left" into tAlign
         if tSameTop then put "topLeft" into tAlign
         else if tSameBottom then put "bottomLeft" into tAlign
         break
      case "column"
         put "top" into tAlign
         if tSameLeft then put "topLeft" into tAlign
         else if tSameRight then put "topRight" into tAlign
         break
      default
         put "topLeft" into tAlign
   end switch

   put the lockMessages into tWas
   put the defaultStack into tDefault
   put char (offset(" of stack ", tOwner) + 4) to -1 of tOwner into tStack
   lock screen
   lock messages
   set the defaultStack to the short name of tStack
   if word 1 of tOwner is "group" then
      create group in tOwner
   else
      create group
   end if
   put the long id of it into tGroup
   set the name of tGroup to toUpper(char 1 of pKind) & char 2 to -1 of pKind
   set the margins of tGroup to 0
   repeat for each line tLine in tSorted
      put item 6 of tLine into tControl
      relayer tControl to front of tGroup
   end repeat
   set the itemDelimiter to comma
   set the lockLoc of tGroup to true
   -- room for the padding the new layout has, so that nothing moves
   if not isContainer(tOwner) then
      put (item 1 of tBounds - kDefaultPadding) & comma & (item 2 of tBounds - kDefaultPadding) & comma & \
            (item 3 of tBounds + kDefaultPadding) & comma & (item 4 of tBounds + kDefaultPadding) into tBounds
   end if
   set the rect of tGroup to tBounds
   set the layout of tGroup to pKind
   set the layoutSpacing of tGroup to tGap
   set the layoutAlign of tGroup to tAlign
   set the defaultStack to tDefault
   set the lockMessages to tWas
   unlock screen
   layoutRefresh tGroup
   return tGroup
end layoutGroupControls
