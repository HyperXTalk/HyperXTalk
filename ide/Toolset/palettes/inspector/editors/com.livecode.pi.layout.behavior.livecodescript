script "com.livecode.pi.layout.behavior"
/*
The editor of the property inspector's Layout tab. It edits the settings of
the layout library (the layout, layoutSpacing, layoutWidth ... custom
properties) and shows only what applies to the selected object:

   a group or a card      how it arranges the controls it holds, and for
                          a group that is not in another layout its size
   a control in a layout  its width, height, limits and place in the order
   anything else          a line saying so, and for several controls a
                          button that makes a layout out of them

The value is the array revIDEGetLayout returns. A change is sent back as
tValue["set"][<property>], which revIDESetLayout applies. The controls come
from the "template" group of stack com.livecode.pi.layout, which is built by
tools/makeeditor.sh of the hxtLayout repository; this script shows, hides
and places them.
*/

constant kAccent = "0,122,255"
constant kGray = "128,128,128"
constant kRowHeight = 27
constant kLabelWidth = 66
constant kTile = 58
constant kTileHeight = 62
constant kMinWidth = 284

local sData      -- what is shown: the array revIDEGetLayout gave
local sMulti     -- several objects are selected
local sShow      -- the names of the controls to show
local sHeight    -- the height the shown controls take
local sPending   -- the id of the message that asks for a new inspector layout

on editorInitialize
   set the editorMinWidth of me to kMinWidth
   set the editorMaxWidth of me to 0
   set the rowShowLabel of me to false
   put empty into sData
   put empty into sShow
   lock screen
   lock messages
   placeControls
   unlock messages
   unlock screen
end editorInitialize

on editorUpdate
   put (the editorConflicted of me is true) into sMulti
   if sMulti then
      put empty into sData
   else
      put the editorValue of me into sData
   end if
   showData
end editorUpdate

on editorResize
   lock screen
   lock messages
   placeControls
   unlock messages
   unlock screen
end editorResize

on editorFinalize
   if sPending is not empty then cancel sPending
   put empty into sPending
   pass editorFinalize
end editorFinalize

-- Fill the controls in, place them, and have the inspector make room if the
-- height changed.
private command showData
   local tOldHeight
   put sHeight into tOldHeight
   lock screen
   lock messages
   fillControls
   placeControls
   unlock messages
   unlock screen
   if sHeight is not tOldHeight then
      if sPending is not empty then cancel sPending
      send "layoutEditorHeightChanged" to me in 0 milliseconds
      put the result into sPending
   end if
end showData

on layoutEditorHeightChanged
   put empty into sPending
   dispatch "inspectorLayout"
end layoutEditorHeightChanged

-- ---------------------------------------------------------------------------
-- What to show

private command fillControls
   put empty into sShow
   if sMulti then
      fillSeveral
      exit fillControls
   end if
   if sData is not an array then exit fillControls
   if sData["available"] is not true then put true into sShow["noLib"]
   if sData["canContain"] is true then fillContainer
   if sData["inLayout"] is true then fillChild
   if sData["canContain"] is not true and sData["inLayout"] is not true then
      put "This control is not in a layout. Put it in a group and choose Row, Column or Wrap for the group, or select it together with its neighbours to make a layout from them." into field "noneText" of me
      put true into sShow["noneText"]
   end if
end fillControls

-- Several objects: they can be made into a layout if they share an owner.
private command fillSeveral
   local tObjects, tObject, tOwner, tSame, tText
   put revIDESelectedObjects() into tObjects
   put true into tSame
   repeat for each line tObject in tObjects
      if word 1 of tObject is among the items of "card,stack" then
         put false into tSame
         exit repeat
      end if
      if tOwner is empty then
         put the long id of the owner of tObject into tOwner
      else if the long id of the owner of tObject is not tOwner then
         put false into tSame
         exit repeat
      end if
   end repeat
   if tSame then
      put the number of lines of tObjects && "controls are selected. Making a layout puts them in a group that keeps the order, spacing and alignment they have now." into tText
      if revIDELayoutAvailable() then
         put true into sShow["makeLayout"]
      else
         put true into sShow["noLib"]
      end if
   else
      put "The selected objects are not all in the same group or on the same card, so they cannot be made into one layout." into tText
   end if
   put tText into field "noneText" of me
   put true into sShow["noneText"]
end fillSeveral

private command fillContainer
   local tKind, tSpacing, tSpread, tAlign, tCount, tKinds
   put "none,row,column,wrap" into tKinds
   if sData["kind"] is "card" then
      -- a card: on its Basic pane, behind a tick box that stands for None
      set the hilite of button "responsive" of me to (sData["layout"] is not "none")
      put true into sShow["responsive"]
      if sData["layout"] is "none" then exit fillContainer
      put "row,column,wrap" into tKinds
   end if
   put "Arrange the controls of this" && sData["kind"] into field "hdrA" of me
   put true into sShow["hdrA"]
   repeat for each item tKind in tKinds
      paintTile tKind, (sData["layout"] is tKind)
      put true into sShow["tile" && tKind]
   end repeat
   if sData["layout"] is "none" then exit fillContainer

   put sData["layoutSpacing"] into tSpacing
   if tSpacing is empty then put 8 into tSpacing
   put (word 1 to -1 of item 1 of tSpacing is "auto") into tSpread
   set the hilite of button "spread" of me to tSpread
   if tSpread and the number of items of tSpacing is 1 then
      put empty into field "gap" of me
      set the enabled of field "gap" of me to false
   else
      put tSpacing into field "gap" of me
      set the enabled of field "gap" of me to true
   end if
   put true into sShow["lblGap"]
   put true into sShow["gap"]
   put true into sShow["spread"]

   if sData["layoutPadding"] is empty then
      -- the library's default: 10, none for a layout inside another
      if sData["inLayout"] is true then
         put 0 into field "padding" of me
      else
         put 10 into field "padding" of me
      end if
   else
      put sData["layoutPadding"] into field "padding" of me
   end if
   put true into sShow["lblPad"]
   put true into sShow["padding"]

   put sData["layoutAlign"] into tAlign
   if tAlign is empty then put "topLeft" into tAlign
   paintAlign tAlign
   put alignWords(tAlign) into field "alignName" of me
   put true into sShow["lblAlign"]
   put true into sShow["alignGrid"]
   put true into sShow["alignName"]

   if sData["layoutRules"] is not empty then
      put the number of lines of sData["layoutRules"] into tCount
      if tCount is 1 then
         put "1 rule for other window widths, set by script (the layoutRules property)." into field "rulesNote" of me
      else
         put tCount && "rules for other window widths, set by script (the layoutRules property)." into field "rulesNote" of me
      end if
      put true into sShow["rulesNote"]
   end if
   if sData["isRoot"] is true then fillOwnSize
end fillContainer

-- A layout group that is not inside another layout: its own size. It is
-- locked, so that it keeps the size the layout gives it, and cannot be
-- resized with the mouse; this is where its size is set.
private command fillOwnSize
   local tName
   put "Size of this group" into field "hdrB" of me
   put true into sShow["hdrB"]
   if word 1 of sData["layoutWidth"] is "fill" or word 1 of sData["layoutHeight"] is "fill" then
      put "Fill follows the window: the group reaches from edge to edge of the card." into field "sizeNote" of me
   else
      put "A layout keeps the size set here, so it is not resized with the mouse. Choose Fill to make it follow the window." into field "sizeNote" of me
   end if
   put true into sShow["sizeNote"]
   fillSize "w", "layoutWidth", "width"
   fillSize "h", "layoutHeight", "height"
   put sData["layoutMinWidth"] into field "minW" of me
   put sData["layoutMinHeight"] into field "minH" of me
   put sData["layoutMaxWidth"] into field "maxW" of me
   put sData["layoutMaxHeight"] into field "maxH" of me
   repeat for each item tName in "lblMin,minW,minX,minH,minHint,lblMax,maxW,maxX,maxH"
      put true into sShow[tName]
   end repeat
end fillOwnSize

private command fillChild
   local tName
   put "Inside" && sData["ownerName"] && "(" & sData["ownerLayout"] & ")" into field "hdrB" of me
   put true into sShow["hdrB"]
   fillSize "w", "layoutWidth", "width"
   fillSize "h", "layoutHeight", "height"

   put sData["layoutMinWidth"] into field "minW" of me
   put sData["layoutMinHeight"] into field "minH" of me
   put sData["layoutMaxWidth"] into field "maxW" of me
   put sData["layoutMaxHeight"] into field "maxH" of me
   repeat for each item tName in "lblMin,minW,minX,minH,minHint,lblMax,maxW,maxX,maxH,ignore"
      put true into sShow[tName]
   end repeat

   set the hilite of button "ignore" of me to (sData["layoutIgnore"] is true)
   if sData["index"] > 0 then
      put sData["index"] && "of" && sData["count"] into field "orderPos" of me
      set the enabled of button "earlier" of me to (sData["index"] > 1)
      set the enabled of button "later" of me to (sData["index"] < sData["count"])
      repeat for each item tName in "lblOrder,earlier,later,orderPos"
         put true into sShow[tName]
      end repeat
   end if
   if word 1 of sData["owner"] is "group" then
      set the label of button "selectOwner" of me to "Select" && sData["ownerName"]
      put true into sShow["selectOwner"]
   end if
end fillChild

-- One of the two size rows: the menu, and a number for Fixed and Fill.
private command fillSize pPrefix, pProperty, pSizeKey
   local tValue, tMode, tMenu, tField, tUnit
   put sData[pProperty] into tValue
   put sizeMode(tValue) into tMode
   put pPrefix & "Mode" into tMenu
   put pPrefix & "Value" into tField
   put pPrefix & "Unit" into tUnit
   set the menuHistory of button tMenu of me to itemOffset(tMode, "fixed,fit,fill")
   put true into sShow["lbl" & toUpper(pPrefix)]
   put true into sShow[tMenu]
   switch tMode
      case "fixed"
         if tValue is a number then
            put tValue into field tField of me
         else
            put sData[pSizeKey] into field tField of me
         end if
         put "px" into field tUnit of me
         set the tooltip of field tField of me to "The size it keeps, in pixels."
         put true into sShow[tField]
         put true into sShow[tUnit]
         break
      case "fill"
         -- a group that is not in a layout shares its room with nothing
         if sData["isRoot"] is true then break
         if word 2 of tValue is a number then
            put word 2 of tValue into field tField of me
         else
            put 1 into field tField of me
         end if
         put "share" into field tUnit of me
         set the tooltip of field tField of me to "How much of the room that is left it takes, compared with the other Fill controls: 2 takes twice as much as 1."
         put true into sShow[tField]
         put true into sShow[tUnit]
         break
   end switch
end fillSize

-- fixed, fit or fill, as the layout library reads the setting
private function sizeMode pValue
   if pValue is empty then
      if sData["canContain"] is true and sData["layout"] is not "none" then return "fit"
      return "fixed"
   end if
   if pValue is a number then return "fixed"
   return word 1 of pValue
end sizeMode

private function alignWords pAlign
   switch pAlign
      case "topLeft"
         return "top left"
      case "topRight"
         return "top right"
      case "bottomLeft"
         return "bottom left"
      case "bottomRight"
         return "bottom right"
      case "center"
         return "centre"
   end switch
   return pAlign
end alignWords

-- The colour of what is chosen: the highlight colour the inspector's own
-- menus and checkboxes use, or a blue where that would hardly show against
-- the background.
private function chosenColor
   local tColor, tBack
   put the effective hiliteColor of me into tColor
   if tColor is not a color or the number of items of tColor is not 3 then return kAccent
   put the effective backgroundColor of me into tBack
   if tBack is a color and the number of items of tBack is 3 then
      if abs(brightness(tColor) - brightness(tBack)) < 70 then return kAccent
   end if
   return tColor
end chosenColor

private function brightness pColor
   return 0.3 * item 1 of pColor + 0.59 * item 2 of pColor + 0.11 * item 3 of pColor
end brightness

private command paintTile pKind, pOn
   local tTile, tColor, tIndex
   put the long id of group ("tile" && pKind) of me into tTile
   if pOn then
      put chosenColor() into tColor
      set the lineSize of graphic "frame" of tTile to 2
      set the textStyle of button "cap" of tTile to "bold"
   else
      put kGray into tColor
      set the lineSize of graphic "frame" of tTile to 1
      set the textStyle of button "cap" of tTile to empty
   end if
   set the foregroundColor of graphic "frame" of tTile to tColor
   -- filled with the inspector's own colour, so that a click anywhere in the
   -- tile lands on it (the inside of an unfilled graphic takes no clicks)
   set the backgroundColor of graphic "frame" of tTile to the effective backgroundColor of me
   set the opaque of graphic "frame" of tTile to true
   repeat with tIndex = 1 to the number of graphics of tTile - 1
      set the backgroundColor of graphic ("blk" && tIndex) of tTile to tColor
   end repeat
end paintTile

private command paintAlign pAlign
   local tGrid, tName
   put the long id of group "alignGrid" of me into tGrid
   repeat for each item tName in "topLeft,top,topRight,left,center,right,bottomLeft,bottom,bottomRight"
      if tName is pAlign then
         set the backgroundColor of graphic ("al" && tName) of tGrid to chosenColor()
         set the blendLevel of graphic ("al" && tName) of tGrid to 0
      else
         set the backgroundColor of graphic ("al" && tName) of tGrid to kGray
         set the blendLevel of graphic ("al" && tName) of tGrid to 60
      end if
   end repeat
end paintAlign

-- ---------------------------------------------------------------------------
-- Where it goes

private command placeControls
   local tLeft, tTop, tWidth, tY, tX, tID, tName, tGap, tKind, tInset
   put the left of me into tLeft
   put the top of me into tTop
   put max(kMinWidth, the width of me) into tWidth
   put tTop into tY
   put tLeft + kLabelWidth into tInset

   repeat for each line tID in the childControlIDs of me
      put the short name of control id tID of me into tName
      set the visible of control id tID of me to (sShow[tName] is true)
   end repeat

   if sShow["noLib"] is true then placeText "noLib", tLeft, tY, tWidth
   if sShow["noneText"] is true then placeText "noneText", tLeft, tY, tWidth
   if sShow["makeLayout"] is true then
      set the topLeft of button "makeLayout" of me to tLeft, tY + 2
      add the height of button "makeLayout" of me + 8 to tY
   end if

   if sShow["responsive"] is true then
      placeInRow "responsive", tLeft, tY
      add kRowHeight to tY
   end if
   if sShow["hdrA"] is true then
      set the width of field "hdrA" of me to tWidth
      set the topLeft of field "hdrA" of me to tLeft, tY
      add 25 to tY
      put min(10, (tWidth - 4 * kTile) div 3) into tGap
      put tLeft into tX
      repeat for each item tKind in "none,row,column,wrap"
         if sShow["tile" && tKind] is not true then next repeat
         set the topLeft of group ("tile" && tKind) of me to tX, tY
         add kTile + tGap to tX
      end repeat
      add kTileHeight + 8 to tY
      if sShow["gap"] is true then
         placeInRow "lblGap", tLeft, tY, kLabelWidth
         placeInRow "gap", tInset, tY, 52
         placeInRow "spread", tInset + 62, tY
         add kRowHeight to tY
         placeInRow "lblPad", tLeft, tY, kLabelWidth
         placeInRow "padding", tInset, tY, 110
         add kRowHeight to tY
         placeInRow "lblAlign", tLeft, tY, kLabelWidth
         set the topLeft of group "alignGrid" of me to tInset, tY + 3
         set the width of field "alignName" of me to tWidth - kLabelWidth - 66
         set the topLeft of field "alignName" of me to tInset + 66, tY + 19
         add 64 to tY
      end if
      if sShow["rulesNote"] is true then placeText "rulesNote", tLeft, tY, tWidth
      add 6 to tY
   end if

   if sShow["hdrB"] is true then
      set the width of field "hdrB" of me to tWidth
      set the topLeft of field "hdrB" of me to tLeft, tY
      add 25 to tY
      if sShow["sizeNote"] is true then placeText "sizeNote", tLeft, tY, tWidth
      placeInRow "lblW", tLeft, tY, kLabelWidth
      placeInRow "wMode", tInset, tY, 112
      placeInRow "wValue", tInset + 120, tY, 48
      placeInRow "wUnit", tInset + 172, tY, 44
      add kRowHeight to tY
      placeInRow "lblH", tLeft, tY, kLabelWidth
      placeInRow "hMode", tInset, tY, 112
      placeInRow "hValue", tInset + 120, tY, 48
      placeInRow "hUnit", tInset + 172, tY, 44
      add kRowHeight to tY
      placeInRow "lblMin", tLeft, tY, kLabelWidth
      placeInRow "minW", tInset, tY, 48
      placeInRow "minX", tInset + 50, tY, 16
      placeInRow "minH", tInset + 68, tY, 48
      placeInRow "minHint", tInset + 122, tY, 90
      add kRowHeight to tY
      placeInRow "lblMax", tLeft, tY, kLabelWidth
      placeInRow "maxW", tInset, tY, 48
      placeInRow "maxX", tInset + 50, tY, 16
      placeInRow "maxH", tInset + 68, tY, 48
      add kRowHeight to tY
      if sShow["earlier"] is true then
         placeInRow "lblOrder", tLeft, tY, kLabelWidth
         placeInRow "earlier", tInset, tY
         placeInRow "later", tInset + the width of button "earlier" of me + 6, tY
         placeInRow "orderPos", tInset + the width of button "earlier" of me + the width of button "later" of me + 16, tY, 70
         add kRowHeight to tY
      end if
      if sShow["ignore"] is true then
         placeInRow "ignore", tInset, tY
         add kRowHeight to tY
      end if
      if sShow["selectOwner"] is true then
         set the width of button "selectOwner" of me to min(tWidth - kLabelWidth, the formattedWidth of button "selectOwner" of me + 16)
         placeInRow "selectOwner", tInset, tY
         add kRowHeight to tY
      end if
   end if

   put max(21, tY - tTop + 4) into sHeight
   set the editorHeight of me to sHeight
end placeControls

-- A control on a row: at pX, centred on the row that starts at pY.
private command placeInRow pName, pX, pY, pWidth
   local tControl
   put the long id of control pName of me into tControl
   if pWidth is not empty then set the width of tControl to pWidth
   set the topLeft of tControl to pX, pY + (kRowHeight - the height of tControl) div 2
end placeInRow

-- A paragraph across the editor; pY moves past it.
private command placeText pName, pX, @pY, pWidth
   set the width of field pName of me to pWidth
   set the height of field pName of me to the formattedHeight of field pName of me + 4
   set the topLeft of field pName of me to pX, pY
   add the height of field pName of me + 6 to pY
end placeText

-- ---------------------------------------------------------------------------
-- What the user does

on mouseUp pButton
   local tTarget, tName, tPart
   if pButton is not 1 then pass mouseUp
   put the long id of the target into tTarget
   put the short name of tTarget into tName
   -- the control of the editor the click was in (a tile, the align grid)
   put tTarget into tPart
   repeat while the long id of the owner of tPart is not the long id of me
      if word 1 of tPart is among the items of "card,stack" then pass mouseUp
      put the long id of the owner of tPart into tPart
   end repeat
   put the short name of tPart into tPart

   if tPart begins with "tile " then
      applySetting "layout", word 2 of tPart
      exit mouseUp
   end if
   if tPart is "alignGrid" then
      if tName begins with "al " then applySetting "layoutAlign", word 2 of tName
      exit mouseUp
   end if

   switch tName
      case "responsive"
         if the hilite of button "responsive" of me then
            applySetting "layout", "column"
         else
            applySetting "layout", "none"
         end if
         break
      case "spread"
         if the hilite of button "spread" of me then
            applySetting "layoutSpacing", "auto"
         else
            applySetting "layoutSpacing", 8
         end if
         break
      case "ignore"
         if the hilite of button "ignore" of me then
            applySetting "layoutIgnore", true
         else
            applySetting "layoutIgnore", empty
         end if
         break
      case "earlier"
      case "later"
         if sData is an array then
            revIDELayoutMove sData["object"], tName
            refreshFromObject
         end if
         break
      case "selectOwner"
         if sData is an array then revIDESelectObjects sData["owner"]
         break
      case "makeLayout"
         revIDELayoutFromSelection
         break
      default
         pass mouseUp
   end switch
end mouseUp

on menuPick pItem
   local tValue
   switch pItem
      case "Fixed"
         put "fixed" into tValue
         break
      case "Fit contents"
         put "fit" into tValue
         break
      case "Fill"
         put "fill" into tValue
         break
      default
         exit menuPick
   end switch
   switch the short name of the target
      case "wMode"
         applySetting "layoutWidth", tValue
         break
      case "hMode"
         applySetting "layoutHeight", tValue
         break
   end switch
end menuPick

on closeField
   commitField the short name of the target
end closeField

on returnInField
   commitField the short name of the target
end returnInField

on enterInField
   commitField the short name of the target
end enterInField

private command commitField pName
   local tText
   put word 1 to -1 of the text of field pName of me into tText
   switch pName
      case "gap"
         if tText is empty then put 8 into tText
         applySetting "layoutSpacing", tText
         break
      case "padding"
         if tText is "0" then put empty into tText
         applySetting "layoutPadding", tText
         break
      case "wValue"
         commitSize "w", "layoutWidth", tText
         break
      case "hValue"
         commitSize "h", "layoutHeight", tText
         break
      case "minW"
         applySetting "layoutMinWidth", tText
         break
      case "minH"
         applySetting "layoutMinHeight", tText
         break
      case "maxW"
         applySetting "layoutMaxWidth", tText
         break
      case "maxH"
         applySetting "layoutMaxHeight", tText
         break
   end switch
end commitField

-- The number beside a size menu: pixels for Fixed, a share for Fill.
private command commitSize pPrefix, pProperty, pText
   local tMode
   put item (the menuHistory of button (pPrefix & "Mode") of me) of "fixed,fit,fill" into tMode
   switch tMode
      case "fixed"
         if pText is empty then put "fixed" into pText
         applySetting pProperty, pText
         break
      case "fill"
         if pText is empty or pText is 1 then
            applySetting pProperty, "fill"
         else
            applySetting pProperty, "fill" && pText
         end if
         break
   end switch
end commitSize

-- Send one changed setting to the object, then show what it has now.
private command applySetting pName, pValue
   local tChange
   if sData is not an array then exit applySetting
   if sData[pName] is pValue then
      -- nothing to change; put back what a field showed before the edit
      showData
      exit applySetting
   end if
   put pValue into tChange[pName]
   set the editorValue["set"] of me to tChange
   updateProperty
   refreshFromObject
end applySetting

private command refreshFromObject
   local tObject
   if sData is not an array then exit refreshFromObject
   put sData["object"] into tObject
   if tObject is empty then exit refreshFromObject
   if not exists(tObject) then exit refreshFromObject
   put revIDEGetLayout(tObject) into sData
   set the editorValue of me to sData
   showData
end refreshFromObject
