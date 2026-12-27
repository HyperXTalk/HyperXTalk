script "com.hyperxtalk.library.hxtfield"
/*
hxtField: a one-line text field with the things an ordinary field
leaves to script: a hint shown while it is empty, a password format that
shows bullets in place of what is typed, and a check of what was typed
(a number, a whole number, an email address, a web address, a date, or a
pattern of your own). Script only: no external, and no widget unless the
control is given an icon, which the SVG Icon widget that comes with
HyperXTalk draws.

   hxtCreateField "Email", "20,20,220,48"
   put the result into tField
   set the hxtPlaceholder of tField to "name@example.com"
   set the hxtValidation of tField to "email"

   hxtCreateField "Password", "20,60,220,88"
   set the hxtPassword of the result to true
   set the hxtPlaceholder of the result to "Password"
   -- later
   put the hxtText of group "Password" into tPassword

The control is an ordinary group whose behaviour is this stack, so it is
saved with the stack it is on; this library only has to be loaded when
that stack opens ('start using' it, or just open it).

The user tabs or clicks into the control and types, as in any field.
Return, Enter, Tab or leaving the field sends hxtTextCommitted, or
hxtTextInvalid when the text does not pass the control's validation.

As a password field every letter is shown as a bullet; the hint, shown
while the field is empty, stays readable. With a reveal delay the letter
just typed stays readable for a moment, as on a phone. The eye button
shows the password as typed and hides it again. While the password is
hidden the field itself holds nothing but bullets, so copying it,
dragging it or reading the field's text gives bullets; Cut, Copy and Undo
do nothing. The password is read from hxtText. It is kept in memory only
and is never saved with the stack: a password field is empty again when
its stack is next opened.

Properties, set and read like built-in ones:

   hxtText               the text. In a password field the real text,
                         whatever the field shows. Setting it needs no
                         message sent afterwards
   hxtPlaceholder        the hint shown while the control is empty
   hxtPlaceholderStyle   the text style of the hint ("plain" by default)
   hxtPlaceholderColor   the colour of the hint (empty for the default)
   hxtAnimated           true to have the hint slide out to the right when
                         the user starts typing, and back in when the
                         control is emptied (false by default)
   hxtAnimationDuration  how long that takes, in milliseconds (250)
   hxtTextColor          the colour of the text (empty for the default)
   hxtFillColor          the colour of the inside (empty for the default)
   hxtBorderColor        the colour of the outline (empty for the default)
   hxtAccentColor        the colour of the outline while the control has
                         the focus (empty for the default)
   hxtErrorColor         the colour of the outline while the text is not
                         valid (empty for the default, a red)
   hxtAppearance         "auto" (the default: follows the system), "light"
                         or "dark"
   hxtCornerRadius       how round the corners are: 12 by default, 0 for
                         square corners
   hxtLeadingIcon        an icon before the text: the name of one of the
                         icons that come with HyperXTalk ("search"), or an
                         SVG path; empty for none
   hxtTrailingIcon       the same, after the text
   hxtIconColor          the colour of the icons (empty for the default)
   hxtIconSize           the size of the icons, in pixels
   hxtLeadingIconOffset  how far the leading icon is from the left edge of
                         the control (8 by default). It stays the same
                         when the control is resized
   hxtTrailingIconOffset how far the trailing icon is from the right edge,
                         or from the eye button of a password field (8)
   hxtAutoScale          true (the default) to have the text and the icons
                         grow and shrink with the height of the control

for passwords:

   hxtPassword           true to make it a password field
   hxtObscured           true while the password is shown as bullets;
                         false shows it as typed. What the eye button
                         changes
   hxtShowButton         true to have the eye button (the default)
   hxtRevealDelay        how long the letter just typed stays readable, in
                         milliseconds; 0 for not at all (250 by default)

and for checking what is typed:

   hxtValidation         "none" (the default), "number" (12, -3.5, .5),
                         "integer" (a whole number), "email", "url", "date"
                         or "pattern". A url starts with http://, https://
                         or ftp:// and has a host name (example.com,
                         localhost) or address, with an optional port,
                         path, query and fragment and no spaces. A date is
                         the year first (2026-12-24)
                         or the day and month in the system's order
                         (24/12/2026), with -, / or . between the numbers,
                         or has the name of a month (24 Dec 2026)
   hxtDateOrder          for "date": "system" (the default), "dmy" or
                         "mdy", for which of the day and the month comes
                         first in a date written in numbers
   hxtPattern            for "pattern": a regular expression the whole
                         text has to match, such as "[A-Z]{2}[0-9]{4}"
   hxtRequired           true when an empty control is not valid (false by
                         default: empty is always valid)
   hxtValidateWhen       "leave" (the default) to check the text when the
                         user presses Return or Enter or leaves the field,
                         or "typing" to check it at every change as well
   hxtValid              whether the text passes now (read only)
   hxtErrorText          why it does not, as a sentence for the user, or
                         empty when it does (read only)

The text is checked when the user presses Return or Enter or leaves the
field. Text that does not pass stays as typed, the control is outlined in
red until the user has changed it into text that does pass, and the
control is sent hxtTextInvalid in place of hxtTextCommitted. With
hxtValidateWhen "typing" the outline also appears as soon as what is
being typed does not pass; the messages are sent as before. A required control that the user tabs
through without typing is sent the message but is not outlined. Text set
by script is not checked: read hxtValid, or send hxtValidate to the
control to have it checked and outlined as if the user had left it, which
is what a form's button does before it uses what was typed:

   dispatch "hxtValidate" to group "Email"
   if the result is false then answer the hxtErrorText of group "Email"

The text font, size and style are the control's own textFont, textSize and
textStyle, and the text is centred in the control's height. With
hxtAutoScale the text and the icons grow and shrink with the height of the
control, keeping the proportion they had; a textSize or hxtIconSize set
since, in the inspector or by script, is the new proportion. Without it
they keep their size. After changing the font or size by script, send
hxtRefresh to the control to have it laid out again.

Messages sent to the control:

   hxtTextChanged pText             the user changed the text
   hxtTextCommitted pText, pHow     the user pressed Return ("return") or
                                    Enter ("enter"), or left the field
                                    ("leave"), and the text is valid
   hxtTextInvalid pText, pHow, pWhy the same, but the text is not valid;
                                    pWhy is the control's hxtErrorText

   hxtLeadingIconClicked            the user clicked the leading icon
   hxtTrailingIconClicked           the user clicked the trailing icon

and messages to send to it:

   hxtValidate                      checks the text and outlines the control
                                    when it does not pass; the result is
                                    true or false. Sends no message
   hxtRefresh                       lays the control out again

The field inside the control also sends what any field sends (openField,
closeField, exitField, textChanged, focusIn, focusOut), which pass through
the control to the card.

The properties are handled by getProp and setProp, so they do nothing while
messages are locked.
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

Title: hxtField

Author: Stam Kapetanakis

Type: library

Version: 1.0.0

Description:
A one-line text field, made by script as a group, with a hint that shows
while it is empty, a password format that shows bullets, and validation of
what is typed as a number, an email address, a web address, a date or a
pattern. The
control's hxtText property holds the text, the real text for a password.
The control is sent hxtTextChanged as the user types, and hxtTextCommitted
or hxtTextInvalid on Return, Enter or leaving the field.

*/

constant kMinWidth = 60
constant kMinHeight = 22
constant kCornerRadius = 12
constant kIconSize = 16
constant kIconOffset = 8

local sJoined
# These belong to one control each: the script locals of a behaviour are
# kept apart for every object that has it.
local sSecret      -- a password field's real text. Never in a property, so never saved
local sShown       -- what a password field was last left showing
local sRevealed    -- true while a password is shown as typed
local sFocused
local sInvalid     -- the text did not pass when the user last left it
local sTouched     -- the user has changed the text since the control got the focus
local sMaskMessage
local sSlideMessage
local sSlideWay
local sSlideStart
local sLaidSize
local sLaidFont

/**
Summary: Makes an hxtField: a one-line field with a hint, a password format and validation

Syntax: hxtCreateField [<pName> [, <pRect> [, <pOwner>]]]

Parameters:
pName: The name of the new control. "hxtField" when empty.
pRect: Its rectangle. 180 by 28 pixels at 20,20 when empty.
pOwner: The long id of a stack, a card or a group to make it in. The current card of the defaultStack when empty.

The result: The long id of the new group.

Example:
hxtCreateField "Email", "20,20,220,48"
put the result into tField
set the hxtPlaceholder of tField to "name@example.com"
set the hxtValidation of tField to "email"

Example:
hxtCreateField "Password", "20,60,220,88"
set the hxtPassword of the result to true

Description:
The new control is a group whose behaviour is this library. Read and set
its text with the hxtText property, and handle hxtTextChanged,
hxtTextCommitted and hxtTextInvalid in its script or anywhere above it in
the message path.

Set its hxtPassword property to true for a password field: the field then
shows bullets and holds nothing else, and the password is read from
hxtText. It is kept in memory only and is not saved with the stack.

Set its hxtValidation property to "number", "integer", "email", "url",
"date" or "pattern" to have what the user types checked when they press Return or
leave the field.
*/
command hxtCreateField pName, pRect, pOwner
   if pName is empty then put "hxtField" into pName
   return newControl(pName, pRect, pOwner)
end hxtCreateField

private function newControl pName, pRect, pOwner
   local tGroup
   if pRect is empty then put "20,20,200,48" into pRect
   lock screen
   lock messages
   put newGroup(pName, pOwner) into tGroup
   create graphic "frame" in tGroup
   set the style of it to "roundRect"
   set the roundRadius of it to 12
   set the opaque of it to true
   create field "hint" in tGroup
   plainField it
   set the lockText of it to true
   set the traversalOn of it to false
   create field "input" in tGroup
   plainField it
   # The eye button: the area that takes the click, the outline of an
   # eye, its pupil, and the stroke across it while the password shows.
   create graphic "btn" in tGroup
   set the style of it to "roundRect"
   set the roundRadius of it to 8
   set the lineSize of it to 0
   set the opaque of it to true
   create graphic "eye1" in tGroup
   set the style of it to "polygon"
   set the opaque of it to false
   create graphic "eye2" in tGroup
   set the style of it to "oval"
   set the lineSize of it to 0
   set the opaque of it to true
   create graphic "eye3" in tGroup
   set the style of it to "line"
   set the opaque of it to false
   set the textSize of tGroup to 13
   set the lockLoc of tGroup to false
   set the selectGroupedControls of tGroup to false
   set the cHxtField of tGroup to true
   set the cPassword of tGroup to false
   set the cPlaceholder of tGroup to "Placeholder text"
   set the cValidation of tGroup to "none"
   set the cRequired of tGroup to false
   set the cHintStyle of tGroup to "plain"
   set the cAppearance of tGroup to "auto"
   set the cShowButton of tGroup to true
   set the cRevealDelay of tGroup to 250
   set the cAnimated of tGroup to false
   set the cDuration of tGroup to 250
   set the behavior of tGroup to the long id of this me
   unlock messages
   dispatch "hxtafLayout" to tGroup with pRect
   unlock screen
   return tGroup
end newControl

--------------------------------------------------------------------------------
-- Which control this is
--------------------------------------------------------------------------------

# The library has to be in the message path to hear that the system has
# changed between light and dark: the engine tells the card, not the
# controls on it. A stack that was only loaded, to be a behaviour, is not,
# so it goes in the back the first time one of its controls is drawn.
private command joinMessagePath
   local tLibrary
   if sJoined is true then exit joinMessagePath
   put true into sJoined
   put the long id of this me into tLibrary
   if the short name of tLibrary is among the lines of the stacksInUse then exit joinMessagePath
   if tLibrary is among the lines of the backScripts then exit joinMessagePath
   insert the script of tLibrary into back
end joinMessagePath

# The script runs both as a library, where me is this stack, and as the
# behaviour of the groups it makes. Every handler of a message the engine
# sends starts by passing on what is not for one of its own groups.
private function isMine
   if word 1 of the name of me is not "group" then return false
   return the cHxtField of me is true
end isMine

private function newGroup pName, pOwner
   local tSaved, tGroup, tStart
   put the defaultStack into tSaved
   if word 1 of pOwner is "group" then
      create group pName in pOwner
      put it into tGroup
   else
      if pOwner is not empty then
         put offset("stack ", pOwner) into tStart
         put char tStart to -1 of pOwner into pOwner
         set the defaultStack to the short name of pOwner
      end if
      create group pName
      put it into tGroup
      set the defaultStack to tSaved
   end if
   set the margins of tGroup to 0
   return tGroup
end newGroup

private command plainField pField
   set the opaque of pField to false
   set the showBorder of pField to false
   set the borderWidth of pField to 0
   set the threeD of pField to false
   set the showFocusBorder of pField to false
   set the dontWrap of pField to true
   set the vScrollbar of pField to false
   set the autoTab of pField to false
   set the lockText of pField to false
   set the traversalOn of pField to true
   set the textAlign of pField to "left"
end plainField

private function box pLeft, pTop, pRight, pBottom
   return pLeft & comma & pTop & comma & pRight & comma & pBottom
end box

private function stackOf pControl
   return char offset("stack ", pControl) to -1 of pControl
end stackOf

private function isPassword
   return the cPassword of me is true
end isPassword

# True while the control holds a password that is not to be read.
private function isHidden
   return (the cPassword of me is true) and (sRevealed is not true)
end isHidden

# How round the corners are. A control made before there was a setting
# has none, and keeps the corners it was made with.
private function cornerRadius
   if the cRadius of me is a number then return the cRadius of me
   return kCornerRadius
end cornerRadius

# Whether the control has an icon: "lead" before the text, "trail" after.
private function iconOf pWhich
   if pWhich is "lead" then return the cLeadIcon of me
   return the cTrailIcon of me
end iconOf

private function hasIcon pWhich
   if iconOf(pWhich) is empty then return false
   return there is a widget pWhich of me
end hasIcon

# The SVG path of an icon given by name, or the path itself.
private function iconPathOf pIcon
   local tPath, tError
   try
      put iconSVGPathFromName(pIcon) into tPath
   catch tError
      put empty into tPath
   end try
   if tPath is not empty then return tPath
   return pIcon
end iconPathOf

# Gives the control an icon, changes it or takes it away. The widget that
# draws it is only made when there is an icon to draw.
private command setIcon pWhich, pIcon
   local tError, tFailed, tRect
   replace return with space in pIcon
   put word 1 to -1 of pIcon into pIcon
   # A new widget is bigger than the control and would stretch it: the
   # control is laid out again for the rectangle it has now.
   put the rect of me into tRect
   lock screen
   if pIcon is empty then
      if there is a widget pWhich of me then
         lock messages
         delete widget pWhich of me
         unlock messages
      end if
   else
      if there is not a widget pWhich of me then
         # Making a widget of a kind that is not loaded does not fail: it
         # leaves an empty widget behind. So the kind is asked for first.
         put "com.livecode.widget.svgpath" is not among the lines of the loadedExtensions into tFailed
         if not tFailed then
            lock messages
            try
               create widget pWhich as "com.livecode.widget.svgpath" in me
               set the rect of widget pWhich of me to box(item 1 of tRect + 2, item 2 of tRect + 2, item 1 of tRect + 8, item 2 of tRect + 8)
               set the traversalOn of widget pWhich of me to false
            catch tError
               put true into tFailed
            end try
            unlock messages
         end if
         if tFailed then
            unlock screen
            throw "hxtField: an icon needs the SVG Icon widget (com.livecode.widget.svgpath), which is not loaded"
         end if
      end if
      # The widget refuses what is neither an icon's name nor a path. The
      # control is left with the icon it had, or none.
      put false into tFailed
      try
         set the iconPath of widget pWhich of me to iconPathOf(pIcon)
      catch tError
         put true into tFailed
      end try
      if tFailed then
         if iconOf(pWhich) is empty then
            lock messages
            delete widget pWhich of me
            unlock messages
         else
            set the iconPath of widget pWhich of me to iconPathOf(iconOf(pWhich))
         end if
         dispatch "hxtafLayout" to me with tRect
         unlock screen
         throw "hxtField: not the name of an icon or an SVG path:" && pIcon
      end if
   end if
   if pWhich is "lead" then
      set the cLeadIcon of me to pIcon
   else
      set the cTrailIcon of me to pIcon
   end if
   dispatch "hxtafLayout" to me with tRect
   unlock screen
end setIcon

private function autoScales
   return the cAutoScale of me is not false
end autoScales

# How far an icon is from its edge of the control.
private function iconOffset pWhich
   local tOffset
   if pWhich is "lead" then
      put the cLeadOffset of me into tOffset
   else
      put the cTrailOffset of me into tOffset
   end if
   if tOffset is a number then return tOffset
   return kIconOffset
end iconOffset

private function hasButton
   return (the cPassword of me is true) and (the cShowButton of me is not false)
end hasButton

private function inputFocused
   local tFocus, tError
   try
      put the focusedObject into tFocus
      if tFocus is empty then return false
      return the long id of tFocus is the long id of field "input" of me
   catch tError
   end try
   return false
end inputFocused

--------------------------------------------------------------------------------
-- Colours
--------------------------------------------------------------------------------

private function systemIsDark
   local tMode, tError
   # Asked for by name at run time, so that the script still compiles on an
   # engine that has no systemAppearance.
   try
      put value("the systemAppearance") into tMode
   catch tError
      put "light" into tMode
   end try
   return tMode is "dark"
end systemIsDark

private function themeOf pControl
   local tTheme, tDark
   switch the cAppearance of pControl
      case "dark"
         put true into tDark
         break
      case "light"
         put false into tDark
         break
      default
         put systemIsDark() into tDark
   end switch
   if tDark then
      put "242,242,247" into tTheme["text"]
      put "170,170,177" into tTheme["secondary"]
      put "135,135,141" into tTheme["hint"]
      put "30,30,32" into tTheme["fill"]
      put "98,98,104" into tTheme["border"]
      put "10,132,255" into tTheme["accent"]
      put "255,69,58" into tTheme["error"]
   else
      put "28,28,30" into tTheme["text"]
      put "100,100,105" into tTheme["secondary"]
      put "135,135,140" into tTheme["hint"]
      put "255,255,255" into tTheme["fill"]
      put "190,190,196" into tTheme["border"]
      put "0,122,255" into tTheme["accent"]
      put "215,0,21" into tTheme["error"]
   end if
   if the cTextColor of pControl is not empty then put the cTextColor of pControl into tTheme["text"]
   if the cHintColor of pControl is not empty then put the cHintColor of pControl into tTheme["hint"]
   if the cFill of pControl is not empty then put the cFill of pControl into tTheme["fill"]
   if the cBorder of pControl is not empty then put the cBorder of pControl into tTheme["border"]
   if the cAccent of pControl is not empty then put the cAccent of pControl into tTheme["accent"]
   if the cErrorColor of pControl is not empty then put the cErrorColor of pControl into tTheme["error"]
   put tTheme["secondary"] into tTheme["icon"]
   if the cIconColor of pControl is not empty then put the cIconColor of pControl into tTheme["icon"]
   return tTheme
end themeOf

--------------------------------------------------------------------------------
-- Laying out and drawing
--------------------------------------------------------------------------------

on hxtafLayout pRect
   local tLeft, tTop, tRight, tBottom, tHigh, tSize, tLine, tMargin
   local tScale, tHalf, tRise, tX, tY, tPoints, tIndex, tButton, tPupil, tInputRight
   local tInputLeft, tIconSize, tIconTop, tOffset
   if not isMine() then pass hxtafLayout
   put item 1 of pRect into tLeft
   put item 2 of pRect into tTop
   put item 3 of pRect into tRight
   put item 4 of pRect into tBottom
   put max(tRight, tLeft + kMinWidth) into tRight
   put max(tBottom, tTop + kMinHeight) into tBottom
   put box(tLeft, tTop, tRight, tBottom) into pRect
   put tBottom - tTop into tHigh
   lock screen
   lock messages
   set the rect of me to pRect
   unlock messages
   stopSlide
   set the rect of graphic "frame" of me to pRect
   # Asked of the field, not the group: with no text size of its own a
   # group does not always report the size its fields inherit.
   put the effective textSize of field "input" of me into tSize
   put the cIconSize of me into tIconSize
   if tIconSize is not a number then put kIconSize into tIconSize
   if autoScales() then
      # The text and the icons grow and shrink with the height of the
      # control, keeping the proportion they had. A size set since the
      # last layout, in the inspector or by script, is the new proportion.
      if the cTextRatio of me is empty or the cLaidHigh of me is empty then
         set the cTextRatio of me to tSize / tHigh
      else if tSize is not the cTextSize of me then
         set the cTextRatio of me to tSize / the cLaidHigh of me
      end if
      put max(8, round(the cTextRatio of me * tHigh)) into tSize
      set the textSize of me to tSize
      set the cTextSize of me to tSize
      if the cIconRatio of me is empty or the cLaidHigh of me is empty then
         set the cIconRatio of me to tIconSize / tHigh
      end if
      put max(6, round(the cIconRatio of me * tHigh)) into tIconSize
      set the cIconSize of me to tIconSize
      set the cLaidHigh of me to tHigh
   end if
   put min(tIconSize, max(6, tHigh - 4)) into tIconSize
   # The eye is drawn for text of size 13 and grows with the text, but
   # never past what the height of the control has room for.
   put min(tSize / 13, (tHigh - 6) / 16) into tScale
   put max(5, round(8 * tScale)) into tHalf
   put max(3, round(5 * tScale)) into tRise
   put max(2, round(2.5 * tScale)) into tPupil
   put tRight - 3 - (2 * tHalf + 10) into tButton
   put tButton + 5 + tHalf into tX
   put tTop + tHigh div 2 into tY
   set the rect of graphic "btn" of me to box(tButton, tTop + 3, tRight - 3, tBottom - 3)
   repeat with tIndex = 0 to 12
      put (tX - tHalf + round(2 * tHalf * tIndex / 12)) & comma & (tY - round(tRise * sin(pi * tIndex / 12))) & return after tPoints
   end repeat
   repeat with tIndex = 11 down to 0
      put (tX - tHalf + round(2 * tHalf * tIndex / 12)) & comma & (tY + round(tRise * sin(pi * tIndex / 12))) & return after tPoints
   end repeat
   delete the last char of tPoints
   set the points of graphic "eye1" of me to tPoints
   set the rect of graphic "eye2" of me to box(tX - tPupil, tY - tPupil, tX + tPupil, tY + tPupil)
   set the points of graphic "eye3" of me to (tX - tHalf + 2) & comma & (tY + tRise + 1) & return & (tX + tHalf - 2) & comma & (tY - tRise - 1)
   set the lineSize of graphic "eye1" of me to max(1, round(tScale))
   set the lineSize of graphic "eye3" of me to max(1, round(tScale))
   if hasButton() then
      put tButton - 3 into tInputRight
   else
      put tRight - 2 into tInputRight
   end if
   # The icons stand where the text would: the leading one at the left,
   # the trailing one at the right, before the eye button when there is
   # one, each at its own distance from that edge.
   put tLeft + 2 into tInputLeft
   put tY - tIconSize div 2 into tIconTop
   if hasIcon("lead") then
      put iconOffset("lead") into tOffset
      set the rect of widget "lead" of me to box(tLeft + tOffset, tIconTop, tLeft + tOffset + tIconSize, tIconTop + tIconSize)
      # The text has a margin of 8 of its own.
      put tLeft + tOffset + tIconSize - 4 into tInputLeft
   end if
   if hasIcon("trail") then
      put iconOffset("trail") into tOffset
      if hasButton() then
         put tButton - tOffset into tX
      else
         put tRight - tOffset into tX
      end if
      set the rect of widget "trail" of me to box(tX - tIconSize, tIconTop, tX, tIconTop + tIconSize)
      put tX - tIconSize - 2 into tInputRight
   end if
   set the rect of field "input" of me to box(tInputLeft, tTop + 2, tInputRight, tBottom - 2)
   # A line of text of a fixed height, with its capital letters centred
   # in the control, which is where the icons are centred too. The engine
   # starts the first line of a field six pixels above its top margin, and
   # the middle of a capital letter is 0.7 of the text size below that
   # (measured from the system font at sizes 10 to 40).
   put round(tSize * 1.3) into tLine
   set the fixedLineHeight of field "input" of me to true
   set the textHeight of field "input" of me to tLine
   set the fixedLineHeight of field "hint" of me to true
   set the textHeight of field "hint" of me to tLine
   put max(0, round(tHigh / 2 - (tSize * 0.7 - 0.6)) + 4) into tMargin
   set the margins of field "input" of me to box(8, tMargin, 4, 0)
   set the rect of field "hint" of me to the rect of field "input" of me
   set the margins of field "hint" of me to box(8, tMargin, 4, 0)
   put tSize into sLaidSize
   put the effective textFont of field "input" of me into sLaidFont
   styleControl
   unlock screen
end hxtafLayout

# The group was resized, with the pointer tool or by setting its rect.
on resizeControl
   if not isMine() then pass resizeControl
   dispatch "hxtafLayout" to me with the rect of me
end resizeControl

private command styleControl
   local tTheme, tHint, tButton, tTip, tName, tRadius
   joinMessagePath
   checkSecret
   put themeOf(the long id of me) into tTheme
   lock screen
   set the backgroundColor of graphic "frame" of me to tTheme["fill"]
   put cornerRadius() into tRadius
   if the roundRadius of graphic "frame" of me is not tRadius then
      set the roundRadius of graphic "frame" of me to tRadius
      # The eye button sits inside the frame, so its corners are tighter.
      set the roundRadius of graphic "btn" of me to max(0, tRadius - 4)
   end if
   if sInvalid is true then
      set the lineSize of graphic "frame" of me to 2
      set the foregroundColor of graphic "frame" of me to tTheme["error"]
   else if sFocused is true then
      set the lineSize of graphic "frame" of me to 2
      set the foregroundColor of graphic "frame" of me to tTheme["accent"]
   else
      set the lineSize of graphic "frame" of me to 1
      set the foregroundColor of graphic "frame" of me to tTheme["border"]
   end if
   set the foregroundColor of field "input" of me to tTheme["text"]
   set the foregroundColor of field "hint" of me to tTheme["hint"]
   put the cHintStyle of me into tHint
   if tHint is empty then put "plain" into tHint
   set the textStyle of field "hint" of me to tHint
   if the text of field "hint" of me is not the cPlaceholder of me then
      put the cPlaceholder of me into field "hint" of me
   end if
   if sSlideWay is empty then
      set the visible of field "hint" of me to (the text of field "input" of me is empty)
   end if
   put hasButton() into tButton
   if sRevealed is true then
      put "Hide password" into tTip
   else
      put "Show password" into tTip
   end if
   set the backgroundColor of graphic "btn" of me to tTheme["fill"]
   set the foregroundColor of graphic "eye1" of me to tTheme["secondary"]
   set the backgroundColor of graphic "eye2" of me to tTheme["secondary"]
   set the foregroundColor of graphic "eye3" of me to tTheme["secondary"]
   repeat for each item tName in "btn,eye1,eye2,eye3"
      set the visible of graphic tName of me to tButton
      set the tooltip of graphic tName of me to tTip
   end repeat
   if tButton then set the visible of graphic "eye3" of me to (sRevealed is true)
   repeat for each item tName in "lead,trail"
      if there is a widget tName of me then
         set the foregroundColor of widget tName of me to tTheme["icon"]
         set the visible of widget tName of me to hasIcon(tName)
      end if
   end repeat
   unlock screen
end styleControl

# The text is laid out for one font and size. When either has been
# changed since, in the inspector or by script, it is laid out again.
private command checkMetrics
   if sLaidSize is empty then exit checkMetrics
   if the effective textSize of field "input" of me is sLaidSize and the effective textFont of field "input" of me is sLaidFont then exit checkMetrics
   dispatch "hxtafLayout" to me with the rect of me
end checkMetrics

--------------------------------------------------------------------------------
-- The hint
--------------------------------------------------------------------------------

private command stopSlide
   if sSlideMessage is not empty then cancel sSlideMessage
   put empty into sSlideMessage
   if sSlideWay is empty then exit stopSlide
   put empty into sSlideWay
   set the rect of field "hint" of me to the rect of field "input" of me
   set the visible of field "hint" of me to (the text of field "input" of me is empty)
end stopSlide

private command startSlide pWay
   if sSlideMessage is not empty then cancel sSlideMessage
   put empty into sSlideMessage
   put pWay into sSlideWay
   put the milliseconds into sSlideStart
   slideStep
end startSlide

# The hint slides by having its left edge moved: the text goes with the
# edge and is cut off at the right, so nothing is drawn outside the
# control.
private command slideStep
   local tDuration, tPart, tRect, tWide, tShift
   put the cDuration of me into tDuration
   if tDuration is not a number or tDuration < 1 then put 1 into tDuration
   put min(1, (the milliseconds - sSlideStart) / tDuration) into tPart
   if tPart >= 1 then
      stopSlide
      exit slideStep
   end if
   put 1 - (1 - tPart) * (1 - tPart) into tPart
   put the rect of field "input" of me into tRect
   put item 3 of tRect - item 1 of tRect into tWide
   if sSlideWay is "out" then
      put round(tWide * tPart) into tShift
   else
      put round(tWide * (1 - tPart)) into tShift
   end if
   put min(tShift, tWide - 2) into tShift
   lock screen
   set the rect of field "hint" of me to box(item 1 of tRect + tShift, item 2 of tRect, item 3 of tRect, item 4 of tRect)
   set the visible of field "hint" of me to true
   unlock screen
   send "hxtafSlide" to me in 16 milliseconds
   put the result into sSlideMessage
end slideStep

on hxtafSlide
   if not isMine() then pass hxtafSlide
   put empty into sSlideMessage
   if sSlideWay is not empty then slideStep
end hxtafSlide

# Shows the hint when the control is empty and hides it when it is not.
private command updateHint pAnimate
   local tEmpty
   put the text of field "input" of me is empty into tEmpty
   if pAnimate is true and the cAnimated of me is true then
      if tEmpty then
         if sSlideWay is "in" then exit updateHint
         if sSlideWay is empty and the visible of field "hint" of me then exit updateHint
         startSlide "in"
      else
         if sSlideWay is "out" then exit updateHint
         if sSlideWay is empty and not the visible of field "hint" of me then exit updateHint
         startSlide "out"
      end if
   else
      stopSlide
      set the visible of field "hint" of me to tEmpty
   end if
end updateHint

--------------------------------------------------------------------------------
-- The text
--------------------------------------------------------------------------------

private function bullets pCount
   local tText
   repeat pCount times
      put numToCodepoint(0x25CF) after tText
   end repeat
   return tText
end bullets

private function commonPrefix pOne, pTwo
   local tCount, tMost
   put min(the number of chars of pOne, the number of chars of pTwo) into tMost
   put 0 into tCount
   repeat while tCount < tMost
      if char (tCount + 1) of pOne is not char (tCount + 1) of pTwo then exit repeat
      add 1 to tCount
   end repeat
   return tCount
end commonPrefix

private function commonSuffix pOne, pTwo
   local tCount, tMost
   put min(the number of chars of pOne, the number of chars of pTwo) into tMost
   put 0 into tCount
   repeat while tCount < tMost
      if char -(tCount + 1) of pOne is not char -(tCount + 1) of pTwo then exit repeat
      add 1 to tCount
   end repeat
   return tCount
end commonSuffix

# Puts text in the field, leaving the caret or selection where it was.
private command writeInput pText
   local tFocused, tChunk, tFrom, tTo, tCount
   if the text of field "input" of me is pText then exit writeInput
   put inputFocused() into tFocused
   if tFocused then put the selectedChunk into tChunk
   lock screen
   put pText into field "input" of me
   if tFocused and tChunk is not empty then
      put the number of chars of pText into tCount
      put min(word 2 of tChunk, tCount + 1) into tFrom
      put min(word 4 of tChunk, tCount) into tTo
      if tTo >= tFrom then
         select char tFrom to tTo of field "input" of me
      else if tTo < 1 then
         select before text of field "input" of me
      else
         select after char tTo of field "input" of me
      end if
   end if
   unlock screen
end writeInput

# Has a password field show its text as it should: bullets, or the text
# as typed while it is revealed.
private command showSecret
   local tText
   if sRevealed is true then
      put sSecret into tText
   else
      put bullets(the number of chars of sSecret) into tText
   end if
   writeInput tText
   put tText into sShown
end showSecret

# A password is not saved with its stack, but the bullets in the field
# are. A password field that has text and no password was left that way
# by a stack that was saved and opened again, and is emptied.
private command checkSecret
   if the cPassword of me is not true then exit checkSecret
   if sSecret is empty and the text of field "input" of me is not empty then
      put empty into field "input" of me
      put empty into sShown
   end if
end checkSecret

private command cancelMask
   if sMaskMessage is not empty then cancel sMaskMessage
   put empty into sMaskMessage
end cancelMask

on hxtafMask
   if not isMine() then pass hxtafMask
   put empty into sMaskMessage
   if isHidden() then showSecret
end hxtafMask

private function currentText
   if the cPassword of me is true then return sSecret
   return line 1 of the text of field "input" of me
end currentText

# The user changed what is in the field: typed, deleted, pasted, cut or
# dropped something.
#
# A hidden password is worked out from what the field now shows. What was
# in the field before was all bullets, so the change is whatever lies
# between the part that is still as it was at the start and the part
# after the caret, which an edit leaves alone. Nothing has to be known
# about which key or command made the change.
private command fieldEdited
   local tShown, tCount, tWas, tCaret, tSuffix, tPrefix, tTyped, tMask, tDelay
   put the text of field "input" of me into tShown
   if tShown contains return then
      # One line only: text pasted with line breaks goes on that line.
      replace return with space in tShown
      writeInput tShown
   end if
   if the cPassword of me is true then
      if sRevealed is true then
         put tShown into sSecret
         put tShown into sShown
      else
         put the number of chars of tShown into tCount
         put the number of chars of sSecret into tWas
         if inputFocused() then
            put word 4 of the selectedChunk into tCaret
         end if
         if tCaret is an integer then
            # What follows the caret is as it was.
            put max(0, min(tCaret, tCount)) into tCaret
            put min(tCount - tCaret, tWas) into tSuffix
            put min(commonPrefix(tShown, sShown), tCaret, tWas - tSuffix) into tPrefix
         else
            # No caret to go by (the field was changed without the focus):
            # the change is what the start and the end do not account for.
            put min(commonPrefix(tShown, sShown), tWas) into tPrefix
            put min(commonSuffix(tShown, sShown), tCount - tPrefix, tWas - tPrefix) into tSuffix
            put tCount - tSuffix into tCaret
         end if
         put char (tPrefix + 1) to tCaret of tShown into tTyped
         if tSuffix > 0 then
            put char 1 to tPrefix of sSecret & tTyped & char -tSuffix to -1 of sSecret into sSecret
         else
            put char 1 to tPrefix of sSecret & tTyped into sSecret
         end if
         put bullets(the number of chars of sSecret) into tMask
         cancelMask
         put the cRevealDelay of me into tDelay
         if tDelay is not a number then put 0 into tDelay
         if the number of chars of tTyped is 1 and tDelay > 0 then
            # The letter just typed stays readable for a moment.
            put tTyped into char tCaret of tMask
            send "hxtafMask" to me in tDelay milliseconds
            put the result into sMaskMessage
         end if
         writeInput tMask
         put tMask into sShown
      end if
   end if
   updateHint true
   put true into sTouched
   recheck true
   dispatch "hxtTextChanged" to me with currentText()
end fieldEdited

# Whether a year, month and day are a day in the calendar.
private function realDate pYear, pMonth, pDay
   local tDays
   if pMonth < 1 or pMonth > 12 or pDay < 1 then return false
   put item pMonth of "31,28,31,30,31,30,31,31,30,31,30,31" into tDays
   if pMonth is 2 and (pYear mod 4 is 0) and ((pYear mod 100 is not 0) or (pYear mod 400 is 0)) then put 29 into tDays
   return pDay <= tDays
end realDate

# Whether the day comes before the month in a date written in numbers:
# "dmy" or "mdy", as the control says or as the system writes a date.
private function dateOrder
   local tFormat
   if the cDateOrder of me is among the items of "dmy,mdy" then return the cDateOrder of me
   put the system dateFormat into tFormat
   if offset("m", tFormat) > 0 and offset("m", tFormat) < offset("d", tFormat) then return "mdy"
   return "dmy"
end dateOrder

# Whether text is a date. Written in numbers it is checked against the
# calendar: the year first (2026-12-24), or the day and the month in the
# control's order (24/12/2026), with -, / or . between them. Written with
# the name of a month it is left to the engine. A bare number is not a
# date, though the engine would take it for one.
private function passesDate pText
   local tA, tB, tSeparator, tYear, tMonth, tDay
   if matchText(pText, "^([0-9]{4})([-/.])([0-9]{1,2})\2([0-9]{1,2})$", tYear, tSeparator, tMonth, tDay) then
      return realDate(tYear, tMonth, tDay)
   end if
   if matchText(pText, "^([0-9]{1,2})([-/.])([0-9]{1,2})\2([0-9]{4}|[0-9]{2})$", tA, tSeparator, tB, tYear) then
      if the number of chars of tYear is 2 then add 2000 to tYear
      if dateOrder() is "mdy" then
         return realDate(tYear, tA, tB)
      end if
      return realDate(tYear, tB, tA)
   end if
   if not matchText(pText, "[A-Za-z]") then return false
   if pText is a date then return true
   set the useSystemDate to true
   return pText is a date
end passesDate

# Why text does not pass the control's validation, as a sentence for the
# user, or empty when it passes.
private function failure pText
   local tPattern, tError, tPasses
   if pText is empty then
      if the cRequired of me is true then return "This field is required."
      return empty
   end if
   switch the cValidation of me
      case "number"
         if matchText(pText, "^[-+]?([0-9]+\.?[0-9]*|\.[0-9]+)$") then return empty
         return "Enter a number."
      case "integer"
         if matchText(pText, "^[-+]?[0-9]+$") then return empty
         return "Enter a whole number."
      case "email"
         if matchText(pText, "^[A-Za-z0-9._%+'-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$") then return empty
         return "Enter an email address, such as name@example.com."
      case "url"
         # A scheme, an optional user, a host (a dotted name or address,
         # localhost, or an IPv6 address in brackets), an optional port,
         # and whatever follows a /, ? or #. No spaces anywhere.
         if matchText(pText, "(?i)^(https?|ftp)://([^\s/?#@]+@)?([a-z0-9-]+(\.[a-z0-9-]+)+|localhost|\[[0-9a-f:.]+\])(:[0-9]{1,5})?([/?#]\S*)?$") then return empty
         return "Enter a web address that starts with http://, https:// or ftp://."
      case "date"
         if passesDate(pText) then return empty
         if dateOrder() is "mdy" then return "Enter a date, such as 12/24/2026."
         return "Enter a date, such as 24/12/2026."
      case "pattern"
         put the cPattern of me into tPattern
         if tPattern is empty then return empty
         put false into tPasses
         try
            put matchText(pText, "^(?:" & tPattern & ")$") into tPasses
         catch tError
         end try
         if tPasses then return empty
         return "This is not in the form that is asked for."
   end switch
   return empty
end failure

# Whether text passes the control's validation.
private function passes pText
   return failure(pText) is empty
end passes

# The user pressed Return or Enter, or left the field.
private command committed pHow
   local tText
   put currentText() into tText
   if passes(tText) then
      if sInvalid is true then
         put false into sInvalid
         styleControl
      end if
      dispatch "hxtTextCommitted" to me with tText, pHow
   else
      # A required control that the user only passed through, as the first
      # control of a stack that opens is, is reported but not outlined.
      if sInvalid is not true and not (pHow is "leave" and tText is empty and sTouched is not true) then
         put true into sInvalid
         styleControl
      end if
      dispatch "hxtTextInvalid" to me with tText, pHow, failure(tText)
   end if
end committed

# The text or the rules have changed. A control that is outlined is
# checked again and keeps its outline until its text passes. A control
# that checks while the user types (pTyped) can gain the outline too.
private command recheck pTyped
   local tInvalid
   if sInvalid is not true and not (pTyped is true and the cValidateWhen of me is "typing") then exit recheck
   put not passes(currentText()) into tInvalid
   if tInvalid is (sInvalid is true) then exit recheck
   put tInvalid into sInvalid
   styleControl
end recheck

private command gotFocus
   if sFocused is true then exit gotFocus
   put true into sFocused
   put false into sTouched
   checkMetrics
   styleControl
end gotFocus

private command lostFocus
   if sFocused is not true then exit lostFocus
   put false into sFocused
   # A letter still readable is hidden at once.
   if sMaskMessage is not empty then
      cancelMask
      if isHidden() then showSecret
   end if
   styleControl
end lostFocus

--------------------------------------------------------------------------------
-- Messages from the engine
--------------------------------------------------------------------------------

on textChanged
   if not isMine() then pass textChanged
   fieldEdited
   pass textChanged
end textChanged

# Return and Enter do not start a new line: they say the text is ready.
on returnInField
   if not isMine() then pass returnInField
   committed "return"
end returnInField

on enterInField
   if not isMine() then pass enterInField
   committed "enter"
end enterInField

on openField
   if not isMine() then pass openField
   gotFocus
   pass openField
end openField

on focusIn
   if not isMine() then pass focusIn
   gotFocus
   pass focusIn
end focusIn

on closeField
   if not isMine() then pass closeField
   lostFocus
   committed "leave"
   pass closeField
end closeField

on exitField
   if not isMine() then pass exitField
   lostFocus
   committed "leave"
   pass exitField
end exitField

on focusOut
   if not isMine() then pass focusOut
   lostFocus
   pass focusOut
end focusOut

# A hidden password cannot be cut or copied, and Undo would bring back
# bullets, not the letters they stood for.
on copyKey
   if not isMine() then pass copyKey
   if isHidden() then exit copyKey
   pass copyKey
end copyKey

on cutKey
   if not isMine() then pass cutKey
   if isHidden() then exit cutKey
   pass cutKey
end cutKey

on undoKey
   if not isMine() then pass undoKey
   if isPassword() then exit undoKey
   pass undoKey
end undoKey

# Nor can it be dragged out of the field or have anything dropped on it.
on dragStart
   if not isMine() then pass dragStart
   if isHidden() then
      set the dragData["text"] to empty
      exit dragStart
   end if
   pass dragStart
end dragStart

on dragEnter
   if not isMine() then pass dragEnter
   if isHidden() then
      set the dragAction to "none"
      exit dragEnter
   end if
   pass dragEnter
end dragEnter

on dragDrop
   if not isMine() then pass dragDrop
   if isHidden() then exit dragDrop
   pass dragDrop
end dragDrop

private function onButton
   return the short name of the target is among the items of "btn,eye1,eye2,eye3"
end onButton

# Which icon the click was on: "lead", "trail" or empty.
private function onIcon
   if word 1 of the name of the target is not "widget" then return empty
   if the short name of the target is among the items of "lead,trail" then return the short name of the target
   return empty
end onIcon

private command iconClicked pWhich, pButton
   if pButton is not 1 then exit iconClicked
   if pWhich is "lead" then
      dispatch "hxtLeadingIconClicked" to me
   else
      dispatch "hxtTrailingIconClicked" to me
   end if
end iconClicked

on mouseDown pButton
   if not isMine() then pass mouseDown
   if onButton() then exit mouseDown
   if onIcon() is not empty then exit mouseDown
   # A click on the edge of the control, outside the field, goes to it.
   if the short name of the target is "frame" and pButton is 1 then
      select after text of field "input" of me
      exit mouseDown
   end if
   pass mouseDown
end mouseDown

on mouseUp pButton
   if not isMine() then pass mouseUp
   if onIcon() is not empty then
      iconClicked onIcon(), pButton
      exit mouseUp
   end if
   if onButton() then
      if pButton is 1 then set the hxtObscured of me to (sRevealed is true)
      exit mouseUp
   end if
   pass mouseUp
end mouseUp

on mouseDoubleUp pButton
   if not isMine() then pass mouseDoubleUp
   if onIcon() is not empty then
      iconClicked onIcon(), pButton
      exit mouseDoubleUp
   end if
   if onButton() then
      if pButton is 1 then set the hxtObscured of me to (sRevealed is true)
      exit mouseDoubleUp
   end if
   pass mouseDoubleUp
end mouseDoubleUp

# The card is opening. A password is hidden again, and the control is
# drawn for the appearance the system has now.
on preOpenControl
   if not isMine() then pass preOpenControl
   if the cPassword of me is true and sRevealed is true then
      put empty into sRevealed
      showSecret
   end if
   checkMetrics
   styleControl
   pass preOpenControl
end preOpenControl

/**
Summary: Checks the text of an hxtField and outlines it when it does not pass

Syntax: dispatch "hxtValidate" to <control>

The result: True when the text passes the control's validation, false when it does not.

Example:
dispatch "hxtValidate" to group "Email"
if the result is false then
   answer the hxtErrorText of group "Email"
   exit mouseUp
end if

Description:
Send hxtValidate to an hxtField to have its text checked as it is when the
user leaves the field: a control whose text does not pass is outlined in
its <hxtErrorColor>, and one that does pass loses its outline. A required
control that is empty is outlined too. No message is sent.

Use it where text is used without the user having left the field, or was
set by script, such as in the button of a form.
*/
on hxtValidate
   local tValid
   if not isMine() then pass hxtValidate
   checkSecret
   put passes(currentText()) into tValid
   if (not tValid) is not (sInvalid is true) then
      put (not tValid) into sInvalid
      styleControl
   end if
   return tValid
end hxtValidate

/**
Summary: Lays an hxtField out again

Syntax: dispatch "hxtRefresh" to <control>

Description:
Send hxtRefresh to an hxtField after changing its textFont or textSize by
script, to have the text centred in the control for the new size.
*/
on hxtRefresh
   if not isMine() then pass hxtRefresh
   dispatch "hxtafLayout" to me with the rect of me
end hxtRefresh

# In the message path this hears, after the card has, that the system
# changed between light and dark or that the stack was given another
# theme, and has every one of its controls on that stack drawn again.
on systemAppearanceChanged
   if word 1 of the name of me is "stack" then refreshStackOf the long id of the target
   pass systemAppearanceChanged
end systemAppearanceChanged

on themeChanged
   if word 1 of the name of me is "stack" then refreshStackOf the long id of the target
   pass themeChanged
end themeChanged

private command refreshStackOf pCard
   local tStack, tCard, tIndex, tControl, tError
   if word 1 of pCard is not "card" then exit refreshStackOf
   put stackOf(pCard) into tStack
   try
      repeat with tCard = 1 to the number of cards of tStack
         repeat with tIndex = 1 to the number of controls of card tCard of tStack
            put the long id of control tIndex of card tCard of tStack into tControl
            if word 1 of tControl is "group" then
               if the cHxtField of tControl is true then
                  dispatch "hxtRefresh" to tControl
               end if
            end if
         end repeat
      end repeat
   catch tError
   end try
end refreshStackOf

--------------------------------------------------------------------------------
-- Properties
--------------------------------------------------------------------------------

/**
Summary: The text of an hxtField

Syntax: set the hxtText of <control> to <text>
Syntax: get the hxtText of <control>

Description:
The text of the control, on one line. In a password field it is the real
text, whatever the field shows: the field itself holds only bullets.

Setting it sends no message and does not outline text that does not pass
the control's validation: read <hxtValid> or send <hxtValidate>.

A password is kept in memory only. It is not saved with the stack, so a
password field is empty when its stack is next opened.
*/
getProp hxtText
   if not isMine() then pass hxtText
   checkSecret
   return currentText()
end hxtText

setProp hxtText pValue
   if not isMine() then pass hxtText
   put line 1 of pValue into pValue
   cancelMask
   if the cPassword of me is true then
      put pValue into sSecret
      showSecret
   else
      writeInput pValue
   end if
   updateHint false
   recheck false
end hxtText

/**
Summary: The hint an hxtField shows while it is empty

Syntax: set the hxtPlaceholder of <control> to <text>
Syntax: get the hxtPlaceholder of <control>

Description:
One line of text, shown greyed while the control is empty. It stays
readable in a password field.
*/
getProp hxtPlaceholder
   if not isMine() then pass hxtPlaceholder
   return the cPlaceholder of me
end hxtPlaceholder

setProp hxtPlaceholder pValue
   if not isMine() then pass hxtPlaceholder
   set the cPlaceholder of me to line 1 of pValue
   styleControl
end hxtPlaceholder

/**
Summary: The text style of an hxtField's hint

Syntax: set the hxtPlaceholderStyle of <control> to <style>
Syntax: get the hxtPlaceholderStyle of <control>

Description:
A text style, such as "plain" (the default), "italic" or "bold", or a list
of styles as the textStyle property takes them.
*/
getProp hxtPlaceholderStyle
   if not isMine() then pass hxtPlaceholderStyle
   if the cHintStyle of me is empty then return "plain"
   return the cHintStyle of me
end hxtPlaceholderStyle

setProp hxtPlaceholderStyle pValue
   local tWas, tError
   if not isMine() then pass hxtPlaceholderStyle
   if pValue is empty then put "plain" into pValue
   # The field says whether it is a text style.
   put the textStyle of field "hint" of me into tWas
   try
      set the textStyle of field "hint" of me to pValue
   catch tError
      set the textStyle of field "hint" of me to tWas
      throw "hxtField: not a text style:" && pValue
   end try
   set the cHintStyle of me to pValue
   styleControl
end hxtPlaceholderStyle

/**
Summary: The colour of an hxtField's hint

Syntax: set the hxtPlaceholderColor of <control> to <color>
Syntax: get the hxtPlaceholderColor of <control>

Description:
A colour, or empty (the default) for a grey that suits the control's
appearance.
*/
getProp hxtPlaceholderColor
   if not isMine() then pass hxtPlaceholderColor
   return the cHintColor of me
end hxtPlaceholderColor

setProp hxtPlaceholderColor pValue
   if not isMine() then pass hxtPlaceholderColor
   set the cHintColor of me to pValue
   styleControl
end hxtPlaceholderColor

/**
Summary: Whether an hxtField's hint slides away when typing starts

Syntax: set the hxtAnimated of <control> to { true | false }
Syntax: get the hxtAnimated of <control>

Description:
When true the hint slides out to the right as the user starts typing and
back in when the control is emptied. False by default. <hxtAnimationDuration>
says how long it takes.
*/
getProp hxtAnimated
   if not isMine() then pass hxtAnimated
   return the cAnimated of me is true
end hxtAnimated

setProp hxtAnimated pValue
   if not isMine() then pass hxtAnimated
   if pValue is not a boolean then throw "hxtField: hxtAnimated is true or false"
   set the cAnimated of me to pValue
   stopSlide
end hxtAnimated

/**
Summary: How long an hxtField's hint takes to slide, in milliseconds

Syntax: set the hxtAnimationDuration of <control> to <milliseconds>
Syntax: get the hxtAnimationDuration of <control>

Description:
A number of milliseconds, 250 by default. Used when <hxtAnimated> is true.
*/
getProp hxtAnimationDuration
   if not isMine() then pass hxtAnimationDuration
   if the cDuration of me is not a number then return 250
   return the cDuration of me
end hxtAnimationDuration

setProp hxtAnimationDuration pValue
   if not isMine() then pass hxtAnimationDuration
   if pValue is not a number or pValue < 0 then throw "hxtField: hxtAnimationDuration is a number of milliseconds"
   set the cDuration of me to round(pValue)
end hxtAnimationDuration

/**
Summary: The colour of an hxtField's text

Syntax: set the hxtTextColor of <control> to <color>
Syntax: get the hxtTextColor of <control>

Description:
A colour, or empty (the default) for one that suits the control's
appearance.
*/
getProp hxtTextColor
   if not isMine() then pass hxtTextColor
   return the cTextColor of me
end hxtTextColor

setProp hxtTextColor pValue
   if not isMine() then pass hxtTextColor
   set the cTextColor of me to pValue
   styleControl
end hxtTextColor

/**
Summary: The colour of the inside of an hxtField

Syntax: set the hxtFillColor of <control> to <color>
Syntax: get the hxtFillColor of <control>

Description:
A colour, or empty (the default) for one that suits the control's
appearance.
*/
getProp hxtFillColor
   if not isMine() then pass hxtFillColor
   return the cFill of me
end hxtFillColor

setProp hxtFillColor pValue
   if not isMine() then pass hxtFillColor
   set the cFill of me to pValue
   styleControl
end hxtFillColor

/**
Summary: The colour of an hxtField's outline

Syntax: set the hxtBorderColor of <control> to <color>
Syntax: get the hxtBorderColor of <control>

Description:
A colour, or empty (the default) for one that suits the control's
appearance. The outline has the <hxtAccentColor> while the control has the
focus and the <hxtErrorColor> while its text is not valid.
*/
getProp hxtBorderColor
   if not isMine() then pass hxtBorderColor
   return the cBorder of me
end hxtBorderColor

setProp hxtBorderColor pValue
   if not isMine() then pass hxtBorderColor
   set the cBorder of me to pValue
   styleControl
end hxtBorderColor

/**
Summary: The colour of an hxtField's outline while it has the focus

Syntax: set the hxtAccentColor of <control> to <color>
Syntax: get the hxtAccentColor of <control>

Description:
A colour, or empty (the default) for the system's blue.
*/
getProp hxtAccentColor
   if not isMine() then pass hxtAccentColor
   return the cAccent of me
end hxtAccentColor

setProp hxtAccentColor pValue
   if not isMine() then pass hxtAccentColor
   set the cAccent of me to pValue
   styleControl
end hxtAccentColor

/**
Summary: Whether an hxtField is drawn light or dark

Syntax: set the hxtAppearance of <control> to { auto | light | dark }
Syntax: get the hxtAppearance of <control>

Description:
With "auto" (the default) the control follows the system and changes with
it. "light" and "dark" fix it. Colours that have been set are kept in
either.
*/
getProp hxtAppearance
   if not isMine() then pass hxtAppearance
   if the cAppearance of me is empty then return "auto"
   return the cAppearance of me
end hxtAppearance

setProp hxtAppearance pValue
   if not isMine() then pass hxtAppearance
   if pValue is not among the items of "auto,light,dark" then throw "hxtField: hxtAppearance is auto, light or dark"
   set the cAppearance of me to pValue
   styleControl
end hxtAppearance

/**
Summary: Whether an hxtField is a password field

Syntax: set the hxtPassword of <control> to { true | false }
Syntax: get the hxtPassword of <control>

Description:
When true every letter is shown as a bullet and the field itself holds
nothing but bullets, so copying it, dragging it or reading the text of the
field gives nothing away; Cut, Copy and Undo do nothing. The password is
read from <hxtText>. It is kept in memory only and is never saved with the
stack.

<hxtShowButton> gives the control a button that shows the password as
typed, and <hxtRevealDelay> keeps the letter just typed readable for a
moment.
*/
getProp hxtPassword
   if not isMine() then pass hxtPassword
   return the cPassword of me is true
end hxtPassword

setProp hxtPassword pValue
   local tText
   if not isMine() then pass hxtPassword
   if pValue is not a boolean then throw "hxtField: hxtPassword is true or false"
   if pValue is (the cPassword of me is true) then exit hxtPassword
   checkSecret
   put currentText() into tText
   cancelMask
   set the cPassword of me to pValue
   put empty into sRevealed
   if pValue then
      put tText into sSecret
      showSecret
   else
      put empty into sSecret
      put empty into sShown
      writeInput tText
   end if
   dispatch "hxtafLayout" to me with the rect of me
end hxtPassword

/**
Summary: How round the corners of an hxtField are

Syntax: set the hxtCornerRadius of <control> to <radius>
Syntax: get the hxtCornerRadius of <control>

Description:
A whole number, 12 by default. Set it to 0 for square corners, to have the
control sit with ordinary fields and buttons.
*/
getProp hxtCornerRadius
   if not isMine() then pass hxtCornerRadius
   return cornerRadius()
end hxtCornerRadius

setProp hxtCornerRadius pValue
   if not isMine() then pass hxtCornerRadius
   if pValue is not a number or pValue < 0 then throw "hxtField: hxtCornerRadius is a number, 0 or more"
   set the cRadius of me to round(pValue)
   styleControl
end hxtCornerRadius

/**
Summary: An icon before the text of an hxtField

Syntax: set the hxtLeadingIcon of <control> to <icon>
Syntax: get the hxtLeadingIcon of <control>

Description:
The name of one of the icons that come with HyperXTalk, such as "search"
(the names the iconNames function lists), or an SVG path of your own.
Empty, the default, for no icon.

The icon stands at the left of the control, as high as a line of text, and
the text starts after it. It has the <hxtIconColor>. When the user clicks
it the control is sent hxtLeadingIconClicked, with no parameters.

The icon is drawn by the SVG Icon widget (com.livecode.widget.svgpath),
which has to be loaded; in a standalone it has to be included.
*/
getProp hxtLeadingIcon
   if not isMine() then pass hxtLeadingIcon
   return iconOf("lead")
end hxtLeadingIcon

setProp hxtLeadingIcon pValue
   if not isMine() then pass hxtLeadingIcon
   setIcon "lead", pValue
end hxtLeadingIcon

/**
Summary: An icon after the text of an hxtField

Syntax: set the hxtTrailingIcon of <control> to <icon>
Syntax: get the hxtTrailingIcon of <control>

Description:
The name of one of the icons that come with HyperXTalk, such as "times
circle" (the names the iconNames function lists), or an SVG path of your
own. Empty, the default, for no icon.

The icon stands at the right of the control, before the eye button of a
password field, and the text ends before it. It has the <hxtIconColor>.
When the user clicks it the control is sent hxtTrailingIconClicked, with
no parameters.

The icon is drawn by the SVG Icon widget (com.livecode.widget.svgpath),
which has to be loaded; in a standalone it has to be included.
*/
getProp hxtTrailingIcon
   if not isMine() then pass hxtTrailingIcon
   return iconOf("trail")
end hxtTrailingIcon

setProp hxtTrailingIcon pValue
   if not isMine() then pass hxtTrailingIcon
   setIcon "trail", pValue
end hxtTrailingIcon

/**
Summary: The colour of an hxtField's icons

Syntax: set the hxtIconColor of <control> to <color>
Syntax: get the hxtIconColor of <control>

Description:
A colour for the <hxtLeadingIcon> and the <hxtTrailingIcon>, or empty (the
default) for one that suits the control's appearance.
*/
getProp hxtIconColor
   if not isMine() then pass hxtIconColor
   return the cIconColor of me
end hxtIconColor

setProp hxtIconColor pValue
   if not isMine() then pass hxtIconColor
   set the cIconColor of me to pValue
   styleControl
end hxtIconColor

/**
Summary: The size of an hxtField's icons, in pixels

Syntax: set the hxtIconSize of <control> to <pixels>
Syntax: get the hxtIconSize of <control>

Description:
The width and height of the <hxtLeadingIcon> and the <hxtTrailingIcon>, 16
by default in a control 28 high. With <hxtAutoScale> the icons grow and
shrink with the height of the control, and the size that is set is kept
as a proportion of that height. An icon is never higher than the control.
*/
getProp hxtIconSize
   if not isMine() then pass hxtIconSize
   if the cIconSize of me is a number then return the cIconSize of me
   return kIconSize
end hxtIconSize

setProp hxtIconSize pValue
   if not isMine() then pass hxtIconSize
   if pValue is not a number or pValue < 1 then throw "hxtField: hxtIconSize is a number of pixels"
   set the cIconSize of me to round(pValue)
   set the cIconRatio of me to round(pValue) / the height of me
   dispatch "hxtafLayout" to me with the rect of me
end hxtIconSize

/**
Summary: How far an hxtField's leading icon is from the left edge of the control

Syntax: set the hxtLeadingIconOffset of <control> to <pixels>
Syntax: get the hxtLeadingIconOffset of <control>

Description:
A number of pixels, 8 by default. It stays the same when the control is
resized, whatever the size of the icon.
*/
getProp hxtLeadingIconOffset
   if not isMine() then pass hxtLeadingIconOffset
   return iconOffset("lead")
end hxtLeadingIconOffset

setProp hxtLeadingIconOffset pValue
   if not isMine() then pass hxtLeadingIconOffset
   if pValue is not a number or pValue < 0 then throw "hxtField: hxtLeadingIconOffset is a number of pixels"
   set the cLeadOffset of me to round(pValue)
   dispatch "hxtafLayout" to me with the rect of me
end hxtLeadingIconOffset

/**
Summary: How far an hxtField's trailing icon is from the right edge of the control

Syntax: set the hxtTrailingIconOffset of <control> to <pixels>
Syntax: get the hxtTrailingIconOffset of <control>

Description:
A number of pixels, 8 by default. In a password field that has its eye
button it is the distance from that button. It stays the same when the
control is resized, whatever the size of the icon.
*/
getProp hxtTrailingIconOffset
   if not isMine() then pass hxtTrailingIconOffset
   return iconOffset("trail")
end hxtTrailingIconOffset

setProp hxtTrailingIconOffset pValue
   if not isMine() then pass hxtTrailingIconOffset
   if pValue is not a number or pValue < 0 then throw "hxtField: hxtTrailingIconOffset is a number of pixels"
   set the cTrailOffset of me to round(pValue)
   dispatch "hxtafLayout" to me with the rect of me
end hxtTrailingIconOffset

/**
Summary: Whether the text and icons of an hxtField grow and shrink with its height

Syntax: set the hxtAutoScale of <control> to { true | false }
Syntax: get the hxtAutoScale of <control>

Description:
True by default: when the control is made higher or lower its text and its
icons change size with it, keeping the proportion they had. A textSize or
<hxtIconSize> set since, in the inspector or by script, is the new
proportion. When false they keep the size they have.
*/
getProp hxtAutoScale
   if not isMine() then pass hxtAutoScale
   return autoScales()
end hxtAutoScale

setProp hxtAutoScale pValue
   if not isMine() then pass hxtAutoScale
   if pValue is not a boolean then throw "hxtField: hxtAutoScale is true or false"
   set the cAutoScale of me to pValue
   # The proportions are taken afresh from the sizes as they are now.
   set the cTextRatio of me to empty
   set the cIconRatio of me to empty
   dispatch "hxtafLayout" to me with the rect of me
end hxtAutoScale

/**
Summary: Whether a password hxtField shows bullets

Syntax: set the hxtObscured of <control> to { true | false }
Syntax: get the hxtObscured of <control>

Description:
True while the password is shown as bullets, false while it is shown as
typed. It is what the control's eye button changes. A password is hidden
again when its card is next opened.
*/
getProp hxtObscured
   if not isMine() then pass hxtObscured
   return sRevealed is not true
end hxtObscured

setProp hxtObscured pValue
   if not isMine() then pass hxtObscured
   if pValue is not a boolean then throw "hxtField: hxtObscured is true or false"
   cancelMask
   put (not pValue) into sRevealed
   if the cPassword of me is true then
      checkSecret
      showSecret
   end if
   styleControl
end hxtObscured

/**
Summary: Whether a password hxtField has a button that shows the password

Syntax: set the hxtShowButton of <control> to { true | false }
Syntax: get the hxtShowButton of <control>

Description:
True by default. The button is only there while <hxtPassword> is true.
*/
getProp hxtShowButton
   if not isMine() then pass hxtShowButton
   return the cShowButton of me is not false
end hxtShowButton

setProp hxtShowButton pValue
   if not isMine() then pass hxtShowButton
   if pValue is not a boolean then throw "hxtField: hxtShowButton is true or false"
   set the cShowButton of me to pValue
   dispatch "hxtafLayout" to me with the rect of me
end hxtShowButton

/**
Summary: How long the letter just typed in a password hxtField stays readable

Syntax: set the hxtRevealDelay of <control> to <milliseconds>
Syntax: get the hxtRevealDelay of <control>

Description:
A number of milliseconds, 250 by default; 0 for not at all.
*/
getProp hxtRevealDelay
   if not isMine() then pass hxtRevealDelay
   if the cRevealDelay of me is not a number then return 0
   return the cRevealDelay of me
end hxtRevealDelay

setProp hxtRevealDelay pValue
   if not isMine() then pass hxtRevealDelay
   if pValue is not a number or pValue < 0 then throw "hxtField: hxtRevealDelay is a number of milliseconds"
   set the cRevealDelay of me to round(pValue)
end hxtRevealDelay

/**
Summary: What the text of an hxtField is checked as

Syntax: set the hxtValidation of <control> to { none | number | integer | email | url | date | pattern }
Syntax: get the hxtValidation of <control>

Description:
- "none" (the default): any text passes.
- "number": 12, -3.5 or .5.
- "integer": a whole number.
- "email": an email address.
- "url": a web address that starts with http://, https:// or ftp:// and
has a host name (example.com, localhost) or an address, with an optional
port, path, query and fragment and no spaces.
- "date": the year first (2026-12-24), or the day and month in the order
<hxtDateOrder> gives (24/12/2026), with -, / or . between the numbers and
checked against the calendar; or a date with the name of a month
(24 Dec 2026).
- "pattern": text that matches the regular expression in <hxtPattern>.

An empty control passes unless <hxtRequired> is true.

The text is checked when the user presses Return or Enter or leaves the
field, and at every change too when <hxtValidateWhen> is "typing". Text
that does not pass stays as typed, the control is outlined in the
<hxtErrorColor> until its text does pass, and it is sent hxtTextInvalid
with the text, how it was entered ("return", "enter" or "leave") and the
<hxtErrorText>, in place of hxtTextCommitted.

Text set by script is not checked: read <hxtValid>, or send <hxtValidate>
to have the control outlined as well.
*/
getProp hxtValidation
   if not isMine() then pass hxtValidation
   if the cValidation of me is empty then return "none"
   return the cValidation of me
end hxtValidation

setProp hxtValidation pValue
   if not isMine() then pass hxtValidation
   if pValue is empty then put "none" into pValue
   if pValue is not among the items of "none,number,integer,email,url,date,pattern" then throw "hxtField: hxtValidation is none, number, integer, email, url, date or pattern"
   set the cValidation of me to pValue
   recheck false
end hxtValidation

/**
Summary: The regular expression the text of an hxtField has to match

Syntax: set the hxtPattern of <control> to <pattern>
Syntax: get the hxtPattern of <control>

Description:
Used when <hxtValidation> is "pattern". The whole text has to match, so
"[A-Z]{2}[0-9]{4}" passes AB1234 and nothing longer. Setting text that is
not a regular expression throws an error.
*/
getProp hxtPattern
   if not isMine() then pass hxtPattern
   return the cPattern of me
end hxtPattern

setProp hxtPattern pValue
   local tError
   if not isMine() then pass hxtPattern
   # A pattern that is a regular expression matches nothing-or-itself;
   # the engine matches nothing at all with one that is not.
   try
      if not matchText(empty, "(?:" & pValue & ")|") then put "bad" into tError
   catch tError
   end try
   if tError is not empty then throw "hxtField: not a regular expression:" && pValue
   set the cPattern of me to pValue
   recheck false
end hxtPattern

/**
Summary: Whether an empty hxtField is not valid

Syntax: set the hxtRequired of <control> to { true | false }
Syntax: get the hxtRequired of <control>

Description:
False by default: an empty control passes whatever its <hxtValidation>.
A required control that the user only tabs through is sent hxtTextInvalid
but is not outlined until they type in it or press Return.
*/
getProp hxtRequired
   if not isMine() then pass hxtRequired
   return the cRequired of me is true
end hxtRequired

setProp hxtRequired pValue
   if not isMine() then pass hxtRequired
   if pValue is not a boolean then throw "hxtField: hxtRequired is true or false"
   set the cRequired of me to pValue
   recheck false
end hxtRequired

/**
Summary: Whether the text of an hxtField passes its validation now

Syntax: get the hxtValid of <control>

Description:
Read only. It is worked out when it is read, from the text as it is, so
it is right for text set by script too. It is true for a control with no
<hxtValidation> that is not <hxtRequired>.

Reading it changes nothing about how the control looks: send <hxtValidate>
to have a control that does not pass outlined as well.
*/
getProp hxtValid
   if not isMine() then pass hxtValid
   checkSecret
   return passes(currentText())
end hxtValid

/**
Summary: Why the text of an hxtField does not pass its validation

Syntax: get the hxtErrorText of <control>

Description:
Read only. A sentence for the user, such as "Enter an email address,
such as name@example.com.", or empty while the text passes. Like <hxtValid>
it is worked out when it is read. The same sentence is the third parameter
of the hxtTextInvalid message.
*/
getProp hxtErrorText
   if not isMine() then pass hxtErrorText
   checkSecret
   return failure(currentText())
end hxtErrorText

/**
Summary: The colour of an hxtField's outline while its text is not valid

Syntax: set the hxtErrorColor of <control> to <color>
Syntax: get the hxtErrorColor of <control>

Description:
A colour, or empty (the default) for a red.
*/
getProp hxtErrorColor
   if not isMine() then pass hxtErrorColor
   return the cErrorColor of me
end hxtErrorColor

setProp hxtErrorColor pValue
   if not isMine() then pass hxtErrorColor
   set the cErrorColor of me to pValue
   styleControl
end hxtErrorColor

/**
Summary: When an hxtField checks what is typed

Syntax: set the hxtValidateWhen of <control> to { leave | typing }
Syntax: get the hxtValidateWhen of <control>

Description:
With "leave" (the default) the text is checked when the user presses
Return or Enter or leaves the field. With "typing" it is checked at every
change as well, so the outline appears as soon as what is being typed does
not pass. The messages are sent on Return, Enter and leaving in both.
*/
getProp hxtValidateWhen
   if not isMine() then pass hxtValidateWhen
   if the cValidateWhen of me is "typing" then return "typing"
   return "leave"
end hxtValidateWhen

setProp hxtValidateWhen pValue
   if not isMine() then pass hxtValidateWhen
   if pValue is empty then put "leave" into pValue
   if pValue is not among the items of "leave,typing" then throw "hxtField: hxtValidateWhen is leave or typing"
   set the cValidateWhen of me to pValue
   recheck false
end hxtValidateWhen

/**
Summary: Whether the day or the month comes first in a date typed into an hxtField

Syntax: set the hxtDateOrder of <control> to { system | dmy | mdy }
Syntax: get the hxtDateOrder of <control>

Description:
Used when <hxtValidation> is "date", for a date written in numbers.
"system" (the default) takes the order from the system's date format.
*/
getProp hxtDateOrder
   if not isMine() then pass hxtDateOrder
   if the cDateOrder of me is among the items of "dmy,mdy" then return the cDateOrder of me
   return "system"
end hxtDateOrder

setProp hxtDateOrder pValue
   if not isMine() then pass hxtDateOrder
   if pValue is empty then put "system" into pValue
   if pValue is not among the items of "system,dmy,mdy" then throw "hxtField: hxtDateOrder is system, dmy or mdy"
   set the cDateOrder of me to pValue
   recheck false
end hxtDateOrder
