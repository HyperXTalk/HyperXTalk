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
-- the rules the device buttons stand for, widest first
constant kDeviceRules = "below 1024,below 768,below 480"

local sData      -- what is shown: sBase, with the chosen rule's settings over it
local sBase      -- the array revIDEGetLayout gave
local sRule      -- the rule being edited ("below 600"); empty: any width
local sRuleObject -- the object sRule belongs to
local sRulesText -- the layoutRules the rule handlers read
local sObjects   -- several selected: their long ids
local sBases     -- several selected: what revIDEGetLayout gave for each
local sSame      -- several selected: they are controls of one layout

constant kMixed = "(mixed)"
constant kChildProps = "layoutWidth,layoutHeight,layoutMinWidth,layoutMaxWidth,layoutMinHeight,layoutMaxHeight,layoutIgnore"
local sMulti     -- several objects are selected
local sShow      -- the names of the controls to show
local sHeight    -- the height the shown controls take
local sPending   -- the id of the message that asks for a new inspector layout

on editorInitialize
   set the editorMinWidth of me to kMinWidth
   set the editorMaxWidth of me to 0
   set the rowShowLabel of me to false
   set the rowFullWidth of me to true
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
      loadSeveral
   else
      put the editorValue of me into sBase
   end if
   buildView
   showData
end editorUpdate

-- Several objects are selected. If they are controls of one layout, their
-- settings in it are shown and changed together.
private command loadSeveral
   local tObject, tCount, tOwner
   put revIDESelectedObjects() into sObjects
   put empty into sBases
   put empty into sBase
   put true into sSame
   put 0 into tCount
   repeat for each line tObject in sObjects
      if word 1 of tObject is among the items of "card,stack" then
         put false into sSame
         exit repeat
      end if
      add 1 to tCount
      put revIDEGetLayout(tObject) into sBases[tCount]
      if sBases[tCount]["inLayout"] is not true then put false into sSame
      if tCount is 1 then
         put sBases[1]["owner"] into tOwner
      else if sBases[tCount]["owner"] is not tOwner then
         put false into sSame
      end if
      if not sSame then exit repeat
   end repeat
   if tCount < 2 then put false into sSame
   if sSame then put sBases[1] into sBase
end loadSeveral

on editorResize
   lock screen
   lock messages
   placeControls
   unlock messages
   tellHeight
   unlock screen
end editorResize

-- The inspector asks the editor for its height. Set with messages locked
-- (as placeControls runs) the value never reached the editor's setProp, and
-- the inspector fell back to measuring the controls, which cut the bottom
-- off the last of them.
private command tellHeight
   set the editorHeight of me to sHeight
end tellHeight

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
   tellHeight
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
   if sMulti and not sSame then
      fillSeveral
      exit fillControls
   end if
   if sData is not an array then exit fillControls
   if sData["available"] is not true then put true into sShow["noLib"]
   if sData["canContain"] is true then fillContainer
   if sData["inLayout"] is true then fillChild
   if sMulti and sSame and sRule is empty and revIDELayoutAvailable() then
      -- Controls of one layout can still be made into a layout of their
      -- own inside it (a row of buttons on a card that is a column):
      -- the button goes under their settings.
      put true into sShow["makeLayout"]
      put true into sShow["makeBelow"]
   end if
   if (sBase["canContain"] is true and sBase["layout"] is not "none") or sBase["inLayout"] is true then
      if sData["available"] is true then fillRuleBar
   end if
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
   if sData["kind"] is "card" and sRule is empty then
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
   if sMulti then
      put the number of lines of sObjects && "controls inside" && sData["ownerName"] && "(" & sData["ownerLayout"] & ")" into field "hdrB" of me
   else
      put "Inside" && sData["ownerName"] && "(" & sData["ownerLayout"] & ")" into field "hdrB" of me
   end if
   put true into sShow["hdrB"]
   fillSize "w", "layoutWidth", "width"
   fillSize "h", "layoutHeight", "height"

   put shown(sData["layoutMinWidth"]) into field "minW" of me
   put shown(sData["layoutMinHeight"]) into field "minH" of me
   put shown(sData["layoutMaxWidth"]) into field "maxW" of me
   put shown(sData["layoutMaxHeight"]) into field "maxH" of me
   repeat for each item tName in "lblMin,minW,minX,minH,minHint,lblMax,maxW,maxX,maxH,ignore"
      put true into sShow[tName]
   end repeat

   set the hilite of button "ignore" of me to (sData["layoutIgnore"] is true)
   if sMulti then
      set the label of button "ignore" of me to "Leave these out of the layout"
   else
      set the label of button "ignore" of me to "Leave out of the layout"
   end if
   set the width of button "ignore" of me to the formattedWidth of button "ignore" of me + 8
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

-- A setting as a field shows it: nothing where the selected controls differ.
private function shown pValue
   if pValue is kMixed then return empty
   return pValue
end shown

-- One of the two size rows: the menu, and a number for Fixed and Fill.
private command fillSize pPrefix, pProperty, pSizeKey
   local tValue, tMode, tMenu, tField, tUnit
   put sData[pProperty] into tValue
   if tValue is kMixed then
      -- the selected controls differ: the menu says so until one is chosen
      set the menuHistory of button (pPrefix & "Mode") of me to 1
      set the label of button (pPrefix & "Mode") of me to "Mixed"
      put true into sShow["lbl" & toUpper(pPrefix)]
      put true into sShow[pPrefix & "Mode"]
      exit fillSize
   end if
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
   if sShow["makeLayout"] is true and sShow["makeBelow"] is not true then
      set the topLeft of button "makeLayout" of me to tLeft, tY + 2
      add the height of button "makeLayout" of me + 8 to tY
   end if

   if sShow["responsive"] is true then
      placeInRow "responsive", tLeft, tY
      add kRowHeight to tY
   end if
   if sShow["dev any"] is true then
      put tLeft into tX
      repeat for each item tKind in "narrow,medium,wide,any"
         set the topLeft of group ("dev" && tKind) of me to tX, tY
         add 68 to tX
      end repeat
      add 62 to tY
      if sShow["ruleNote"] is true then placeText "ruleNote", tLeft, tY, tWidth
      if sShow["removeRule"] is true then
         set the topLeft of button "removeRule" of me to tLeft, tY
         add the height of button "removeRule" of me + 6 to tY
      end if
      add 4 to tY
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
      placeTimes "minX", tInset + 48, tY, 20
      placeInRow "minH", tInset + 68, tY, 48
      placeInRow "minHint", tInset + 122, tY, 90
      add kRowHeight to tY
      placeInRow "lblMax", tLeft, tY, kLabelWidth
      placeInRow "maxW", tInset, tY, 48
      placeTimes "maxX", tInset + 48, tY, 20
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

   if sShow["makeLayout"] is true and sShow["makeBelow"] is true then
      set the topLeft of button "makeLayout" of me to tLeft, tY + 8
      add the height of button "makeLayout" of me + 14 to tY
   end if

   put max(21, tY - tTop + 4) into sHeight
end placeControls

-- A control on a row: at pX, centred on the row that starts at pY.
private command placeInRow pName, pX, pY, pWidth
   local tControl
   put the long id of control pName of me into tControl
   if pWidth is not empty then set the width of tControl to pWidth
   set the topLeft of tControl to pX, pY + (kRowHeight - the height of tControl) div 2
end placeInRow

-- The multiplication sign between two size fields, midway in the gap
-- (pX, pWidth) between them. The label is made as wide as its text and that
-- is centred in the gap: centred text in a wider label sat left of the
-- middle.
private command placeTimes pName, pX, pY, pWidth
   local tTextWidth
   set the textAlign of field pName of me to "left"
   put the formattedWidth of field pName of me into tTextWidth
   -- 2 right and 3 down: the sign is drawn left of and above the middle
   -- of its own box
   placeInRow pName, pX + round((pWidth - tTextWidth) / 2) + 2, pY + 3, tTextWidth
end placeTimes

-- A paragraph across the editor; pY moves past it.
private command placeText pName, pX, @pY, pWidth
   -- kept clear of the inspector's scrollbar, which lies over the right edge
   set the width of field pName of me to pWidth - 16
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

   if tPart begins with "dev " then
      chooseDevice word 2 of tPart
      exit mouseUp
   end if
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
      case "removeRule"
         removeRule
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
   if sData[pName] is pValue or (sData[pName] is kMixed and pValue is empty) then
      -- nothing to change; put back what a field showed before the edit
      showData
      exit applySetting
   end if
   if sMulti and sRule is not empty then
      -- each control has rules of its own, so each gets its own change
      applyToEach pName, pValue
      exit applySetting
   end if
   if sRule is empty then
      put pValue into tChange[pName]
   else
      -- into the rule: "none" there is a real setting, empty takes it out
      put rulesWith(sRule, pName, pValue) into tChange["layoutRules"]
   end if
   set the editorValue["set"] of me to tChange
   updateProperty
   refreshFromObject
end applySetting

-- Several controls and a width chosen: the setting goes into that rule of
-- each of them (pName empty: the rule is taken out of each).
private command applyToEach pName, pValue
   local tObject, tChange
   repeat for each line tObject in sObjects
      if not exists(tObject) then next repeat
      put the layoutRules of tObject into sRulesText
      put empty into tChange
      put rulesWith(sRule, pName, pValue) into tChange["set"]["layoutRules"]
      revIDESetLayout tObject, "layout", tChange
   end repeat
   refreshFromObject
end applyToEach

private command refreshFromObject
   local tObject
   if sMulti then
      loadSeveral
      buildView
      showData
      exit refreshFromObject
   end if
   if sData is not an array then exit refreshFromObject
   put sData["object"] into tObject
   if tObject is empty then exit refreshFromObject
   if not exists(tObject) then exit refreshFromObject
   put revIDEGetLayout(tObject) into sBase
   set the editorValue of me to sBase
   buildView
   showData
end refreshFromObject

-- ---------------------------------------------------------------------------
-- Rules: settings that apply to some window widths only. A rule is one line
-- of the layoutRules, "below 600: layout=column; layoutSpacing=4". While one
-- is chosen in the menu the controls show the object's settings with the
-- rule's over them, and what is changed goes into the rule.

private command buildView
   local tView, tName, i
   put sBase into sData
   put sBase["layoutRules"] into sRulesText
   if sBase is not an array then
      put empty into sRule
      exit buildView
   end if
   -- the width being worked on belongs to the stack, so that it stays
   -- while one control after another is selected
   set the itemDelimiter to tab
   put item 1 of the cREVGeneral["layoutPreview"] of previewStack() into sRule
   set the itemDelimiter to comma
   if sRule is not among the items of kDeviceRules then put empty into sRule
   put viewOf(sBase) into sData
   if sMulti and sSame then
      -- several controls: a setting they do not share shows as mixed
      repeat with i = 2 to the number of lines of the keys of sBases
         put viewOf(sBases[i]) into tView
         repeat for each item tName in kChildProps
            if tView[tName] is not sData[tName] then put kMixed into sData[tName]
         end repeat
      end repeat
      put false into sData["canContain"]
      put false into sData["isRoot"]
      put 0 into sData["index"]
   end if
   put sBase["layoutRules"] into sRulesText
end buildView

-- What one object's settings are at the chosen width: its own, with the
-- rules for that width and the wider ones over them.
private function viewOf pBase
   local tSettings, tName, tHead
   if sRule is empty then return pBase
   put pBase["layoutRules"] into sRulesText
   -- a narrower width starts from what the wider ones have
   repeat for each item tHead in kDeviceRules
      put ruleSettings(tHead) into tSettings
      repeat for each key tName in tSettings
         if tName is "order" then next repeat
         put tSettings[tName] into pBase[tName]
      end repeat
      if tHead is sRule then exit repeat
   end repeat
   return pBase
end viewOf

-- "below 600" from a line of the rules
private function ruleHead pLine
   local tColon, tHead
   put offset(":", pLine) into tColon
   if tColon is 0 then return empty
   put char 1 to tColon - 1 of pLine into tHead
   return toLower(word 1 of tHead) && word 2 of tHead
end ruleHead

-- The settings of a rule by name, and their names in order in ["order"].
private function ruleSettings pRule
   local tLine, tBody, tPair, tEq, tName, tSettings, tValue
   repeat for each line tLine in sRulesText
      if ruleHead(tLine) is not pRule then next repeat
      put char offset(":", tLine) + 1 to -1 of tLine into tBody
      replace ";" with return in tBody
      repeat for each line tPair in tBody
         put offset("=", tPair) into tEq
         if tEq is 0 then next repeat
         put char 1 to tEq - 1 of tPair into tName
         put word 1 of tName into tName
         if tName is empty then next repeat
         if tName is not among the lines of tSettings["order"] then put tName & return after tSettings["order"]
         put char tEq + 1 to -1 of tPair into tValue
         put word 1 to -1 of tValue into tSettings[tName]
      end repeat
   end repeat
   return tSettings
end ruleSettings

-- The rules with one setting of a rule changed (empty: taken out), or with
-- pName empty the rules without that rule.
private function rulesWith pRule, pName, pValue
   local tSettings, tLine, tOut, tNew, tName, tPlaced
   put ruleSettings(pRule) into tSettings
   if pName is not empty then
      if pValue is empty then
         delete variable tSettings[pName]
      else
         if pName is not among the lines of tSettings["order"] then put pName & return after tSettings["order"]
         put pValue into tSettings[pName]
      end if
      repeat for each line tName in tSettings["order"]
         if tName is not among the keys of tSettings then next repeat
         if tNew is not empty then put "; " after tNew
         put tName & "=" & tSettings[tName] after tNew
      end repeat
      if tNew is not empty then put pRule & ": " before tNew
   end if
   put false into tPlaced
   repeat for each line tLine in sRulesText
      if word 1 of tLine is empty then next repeat
      if ruleHead(tLine) is pRule then
         if not tPlaced and tNew is not empty then put tNew & return after tOut
         put true into tPlaced
      else
         put tLine & return after tOut
      end if
   end repeat
   if not tPlaced and tNew is not empty then put tNew & return after tOut
   if tOut is not empty then delete the last char of tOut
   sort lines of tOut descending numeric by layoutRuleRank(each)
   return tOut
end rulesWith

-- The rule of a width button: narrow, medium, wide; empty for "any", which
-- is the object's own settings. (They are plain widths, not devices: the
-- engine does not aim at phones and tablets for now.)
private function deviceRule pDevice
   switch pDevice
      case "wide"
         return item 1 of kDeviceRules
      case "medium"
         return item 2 of kDeviceRules
      case "narrow"
         return item 3 of kDeviceRules
   end switch
   return empty
end deviceRule

private function deviceName pDevice
   switch pDevice
      case "wide"
         return "Wide"
      case "medium"
         return "Medium"
      case "narrow"
         return "Narrow"
   end switch
   return "Any width"
end deviceName

-- Rules sort widest first, so that a narrower device's settings come after
-- and win; the ones that are not a device's (made by script) stay in front.
function layoutRuleRank pLine
   local tHead
   put ruleHead(pLine) into tHead
   if tHead is not among the items of kDeviceRules then return 100000
   return word 2 of tHead
end layoutRuleRank

private function windowWidth
   local tObject
   put sBase["object"] into tObject
   repeat while word 1 of tObject is not among the items of "card,stack"
      put the long id of the owner of tObject into tObject
   end repeat
   return the width of tObject
end windowWidth

private command fillRuleBar
   local tDevice, tRule, tTile, tOn, tHas, tColor, tNow, tText, tLine, tOthers
   repeat for each item tDevice in "narrow,medium,wide,any"
      put deviceRule(tDevice) into tRule
      put the long id of group ("dev" && tDevice) of me into tTile
      put (tRule is sRule) into tOn
      put false into tHas
      if tRule is not empty then put (the keys of ruleSettings(tRule) is not empty) into tHas
      if tOn then
         set the backgroundColor of graphic "pill" of tTile to chosenColor()
         put "255,255,255" into tColor
      else
         set the backgroundColor of graphic "pill" of tTile to the effective backgroundColor of me
         put kGray into tColor
      end if
      set the foregroundColor of graphic "body" of tTile to tColor
      if tOn then
         set the textStyle of button "cap1" of tTile to "bold"
      else
         set the textStyle of button "cap1" of tTile to empty
      end if
      set the backgroundColor of graphic "dot" of tTile to tColor
      set the visible of graphic "dot" of tTile to tHas
      if tRule is empty then
         set the tooltip of tTile to "Any width: the settings for a window of any width, which the others start from. Gives the window back the width it had."
      else
         set the tooltip of tTile to deviceName(tDevice) & ": settings for a window under" && word 2 of tRule && "wide. Makes the window that narrow, to show them. A dot marks a width that has settings of its own."
      end if
      put true into sShow["dev" && tDevice]
   end repeat
   if sRule is empty then
      repeat for each line tLine in sBase["layoutRules"]
         if word 1 of tLine is empty then next repeat
         if ruleHead(tLine) is not among the items of kDeviceRules then add 1 to tOthers
      end repeat
      if tOthers > 0 then
         put "There are also rules for other window widths, made by script (the layoutRules property)." into field "ruleNote" of me
         put true into sShow["ruleNote"]
      end if
      exit fillRuleBar
   end if
   put windowWidth() into tNow
   repeat for each item tDevice in "narrow,medium,wide"
      if deviceRule(tDevice) is sRule then put deviceName(tDevice) into tText
   end repeat
   put ": what is changed below applies only while the window is under" && word 2 of sRule && "wide; the rest is as on the wider ones." after tText
   if tNow < word 2 of sRule then
      put " The window is" && tNow && "wide now, so it shows." after tText
   else
      put " The window is" && tNow && "wide now, so it does not show yet." after tText
   end if
   put tText into field "ruleNote" of me
   put true into sShow["ruleNote"]
   if the keys of ruleSettings(sRule) is not empty then
      set the label of button "removeRule" of me to "Clear this width's settings"
      set the width of button "removeRule" of me to the formattedWidth of button "removeRule" of me + 16
      set the tooltip of button "removeRule" of me to "Take out the settings made for this width, so that it is as the wider ones again."
      put true into sShow["removeRule"]
   end if
end fillRuleBar

-- The stack the object is in.
private function previewStack
   local tObject
   put sBase["object"] into tObject
   repeat while word 1 of tObject is not "stack"
      put the long id of the owner of tObject into tObject
   end repeat
   return tObject
end previewStack

-- Choosing a width makes the window that wide, so that what is changed
-- shows; "any" gives it back the width it had. What was chosen and the
-- width to go back to are kept with the stack.
private command chooseDevice pDevice
   local tStack, tRule, tWas, tOriginal, tWidth, tRect
   if sBase is not an array then exit chooseDevice
   put previewStack() into tStack
   put deviceRule(pDevice) into tRule
   put the cREVGeneral["layoutPreview"] of tStack into tWas
   set the itemDelimiter to tab
   put item 2 of tWas into tOriginal
   set the itemDelimiter to comma
   if tRule is empty then
      put tOriginal into tWidth
      set the cREVGeneral["layoutPreview"] of tStack to empty
   else
      if tOriginal is not an integer then put the width of tStack into tOriginal
      set the cREVGeneral["layoutPreview"] of tStack to tRule & tab & tOriginal
      switch pDevice
         case "narrow"
            put 400 into tWidth
            break
         case "medium"
            put 640 into tWidth
            break
         default
            put 900 into tWidth
      end switch
   end if
   if tWidth is an integer and tWidth > 0 and tWidth is not the width of tStack then
      -- from its left edge, which stays where it is
      put the rect of tStack into tRect
      put item 1 of tRect + tWidth into item 3 of tRect
      set the rect of tStack to tRect
   end if
   refreshFromObject
end chooseDevice

private command removeRule
   local tChange
   if sRule is empty then exit removeRule
   if sMulti then
      applyToEach empty, empty
      exit removeRule
   end if
   put rulesWith(sRule, empty, empty) into tChange["layoutRules"]
   if tChange["layoutRules"] is sBase["layoutRules"] then
      buildView
      showData
      exit removeRule
   end if
   set the editorValue["set"] of me to tChange
   updateProperty
   refreshFromObject
end removeRule
