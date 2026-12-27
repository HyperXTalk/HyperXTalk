script "TestHxtFieldLib"
/*
Tests for the hxtField library. Run with the test runner:

   <engine> -ui tests/_testrunner.livecodescript run \
      extensions/script-libraries/hxtfield/tests/hxtfield.livecodescript

The edits a user makes are stood in for by changing the field and sending
it textChanged, which is all the library is told of a real edit.
*/

global gPfChanged, gPfCommitted, gPfKeys, gPfInvalid, gPfIcons

on TestSetup
   local tLibFilename
   put TestGetEngineRepositoryPath() & \
         "/extensions/script-libraries/hxtfield/hxtfield.livecodescript" \
         into tLibFilename
   start using stack tLibFilename
   insert the script of me into back
   put empty into gPfChanged
   put empty into gPfCommitted
   put empty into gPfInvalid
   create invisible stack "pfTest"
   set the defaultStack to "pfTest"
end TestSetup

on TestTeardown
   remove the script of me from back
end TestTeardown

on hxtTextChanged pText
   put pText & return after gPfChanged
end hxtTextChanged

on hxtTextCommitted pText, pHow
   put pText & "|" & pHow & return after gPfCommitted
end hxtTextCommitted

on hxtLeadingIconClicked
   put "lead" & return after gPfIcons
end hxtLeadingIconClicked

on hxtTrailingIconClicked
   put "trail" & return after gPfIcons
end hxtTrailingIconClicked

on hxtTextInvalid pText, pHow, pWhy
   if pWhy is empty then put "no reason given" into pWhy
   put pText & "|" & pHow & "|" & pWhy & return after gPfInvalid
end hxtTextInvalid

# an hxtField made into a password field.
command makePasswordField
   local tField
   hxtCreateField "Password Field"
   put the result into tField
   set the hxtPassword of tField to true
   set the hxtPlaceholder of tField to "Password"
   return tField
end makePasswordField

private function bullets pCount
   local tText
   repeat pCount times
      put numToCodepoint(0x25CF) after tText
   end repeat
   return tText
end bullets

private function shown pControl
   return the text of field "input" of pControl
end shown

# True when the test stack can be opened and a caret put in the field,
# which an engine with no windows may not do.
private function canSelectIn pControl
   local tError
   try
      go stack "pfTest"
      select after char 2 of field "input" of pControl
      return word 4 of the selectedChunk is 2
   catch tError
   end try
   return false
end canSelectIn

# Stands in for the user: the field is changed, the caret is put where an
# edit would leave it, and the field is told its text changed.
private command userEdit pControl, pText, pCaret
   put pText into field "input" of pControl
   if pCaret is not empty then
      if pCaret < 1 then
         select before text of field "input" of pControl
      else
         select after char pCaret of field "input" of pControl
      end if
   end if
   dispatch "textChanged" to field "input" of pControl
end userEdit

on TestCreate
   local tField, tPassword
   hxtCreateField "Email", "20,20,220,48"
   put the result into tField
   TestAssert "placeholder field is a group", word 1 of tField is "group"
   TestAssert "named as asked", the short name of tField is "Email"
   TestAssert "has the rect asked for", the rect of tField is "20,20,220,48"
   TestAssert "behaviour is the library", the short name of the behavior of tField is "com.hyperxtalk.library.hxtfield"
   TestAssert "is not a password field", the hxtPassword of tField is false
   TestAssert "has a default hint", the hxtPlaceholder of tField is "Placeholder text"
   TestAssert "starts empty", the hxtText of tField is empty

   makePasswordField
   put the result into tPassword
   TestAssert "default name", the short name of tField is "Email" and the short name of tPassword is "Password Field"
   TestAssert "is a password field", the hxtPassword of tPassword is true
   TestAssert "starts obscured", the hxtObscured of tPassword is true
   TestAssert "has the eye button", the visible of graphic "btn" of tPassword
   TestAssert "an empty password field shows its hint, readable", the visible of field "hint" of tPassword and the text of field "hint" of tPassword is "Password"
   TestAssert "a text field has no eye button", not the visible of graphic "btn" of tField
   TestAssert "only the input takes the focus", the traversalOn of field "input" of tField and not the traversalOn of field "hint" of tField
end TestCreate

on TestTextAndPlaceholder
   local tField
   hxtCreateField
   put the result into tField
   TestAssert "hint shows while empty", the visible of field "hint" of tField
   TestAssert "hint has the placeholder", the text of field "hint" of tField is "Placeholder text"

   set the hxtText of tField to "hello"
   TestAssert "text reads back", the hxtText of tField is "hello"
   TestAssert "field shows the text", shown(tField) is "hello"
   TestAssert "hint hidden once there is text, with nothing sent", not the visible of field "hint" of tField

   set the hxtText of tField to empty
   TestAssert "hint back when emptied", the visible of field "hint" of tField

   set the hxtText of tField to "one" & return & "two"
   TestAssert "one line only", the hxtText of tField is "one"

   set the hxtPlaceholder of tField to "Your name"
   TestAssert "placeholder reads back", the hxtPlaceholder of tField is "Your name"
   TestAssert "hint follows the placeholder", the text of field "hint" of tField is "Your name"

   set the hxtPlaceholderStyle of tField to "italic"
   TestAssert "hint style", the textStyle of field "hint" of tField is "italic"

   userEdit tField, "typed", empty
   TestAssert "typing hides the hint", not the visible of field "hint" of tField
   TestAssert "typing reports the text", line -1 of gPfChanged is "typed"
   TestAssert "typed text reads back", the hxtText of tField is "typed"
end TestTextAndPlaceholder

on TestPasswordByScript
   local tField
   makePasswordField
   put the result into tField
   set the hxtText of tField to "s3cret"
   TestAssert "password reads back", the hxtText of tField is "s3cret"
   TestAssert "field holds bullets only", shown(tField) is bullets(6)
   TestAssert "hint hidden", not the visible of field "hint" of tField

   set the hxtObscured of tField to false
   TestAssert "revealed shows the password", shown(tField) is "s3cret"
   TestAssert "still reads back", the hxtText of tField is "s3cret"
   TestAssert "stroke across the eye while revealed", the visible of graphic "eye3" of tField
   set the hxtObscured of tField to true
   TestAssert "obscured again", shown(tField) is bullets(6)
   TestAssert "no stroke while hidden", not the visible of graphic "eye3" of tField

   TestAssert "password is in no property of the control", "s3cret" is not in the customProperties of tField and "s3cret" is not in the properties of tField

   set the hxtPassword of tField to false
   TestAssert "as a text field it shows the text", shown(tField) is "s3cret"
   TestAssert "no eye button on a text field", not the visible of graphic "btn" of tField
   set the hxtPassword of tField to true
   TestAssert "as a password field it is bullets again", shown(tField) is bullets(6)
   TestAssert "text kept through the change", the hxtText of tField is "s3cret"

   set the hxtShowButton of tField to false
   TestAssert "eye button can be left out", not the visible of graphic "btn" of tField
   TestAssert "field takes the room of the button", the right of field "input" of tField > the left of graphic "btn" of tField
end TestPasswordByScript

on TestPasswordEdits
   local tField, tCanSelect
   makePasswordField
   put the result into tField
   set the hxtRevealDelay of tField to 0

   # Typing at the end, one letter at a time.
   userEdit tField, "a", empty
   userEdit tField, bullets(1) & "b", empty
   userEdit tField, bullets(2) & "c", empty
   TestAssert "typed letters gathered", the hxtText of tField is "abc"
   TestAssert "typed letters hidden", shown(tField) is bullets(3)
   TestAssert "each change reported with the real text", line -1 of gPfChanged is "abc"

   # Paste at the end.
   userEdit tField, bullets(3) & "def", empty
   TestAssert "pasted text gathered", the hxtText of tField is "abcdef"
   TestAssert "pasted text hidden", shown(tField) is bullets(6)

   # Backspace at the end.
   userEdit tField, bullets(5), empty
   TestAssert "backspace takes the last letter", the hxtText of tField is "abcde"

   # Select all and type.
   userEdit tField, "x", empty
   TestAssert "typing over everything", the hxtText of tField is "x"

   # Cleared.
   userEdit tField, empty, empty
   TestAssert "emptied", the hxtText of tField is empty
   TestAssert "hint back", the visible of field "hint" of tField

   # Edits in the middle need the caret, so the field has to have the focus.
   set the hxtText of tField to "abcdef"
   put canSelectIn(tField) into tCanSelect
   if not tCanSelect then
      TestSkip "edits in the middle of a password", "no selection without a window"
      exit TestPasswordEdits
   end if
   userEdit tField, bullets(2) & "X" & bullets(4), 3
   TestAssert "letter typed in the middle", the hxtText of tField is "abXcdef"
   userEdit tField, bullets(6), 2
   TestAssert "letter deleted from the middle", the hxtText of tField is "abcdef"
   userEdit tField, bullets(5), 0
   TestAssert "first letter deleted", the hxtText of tField is "bcdef"
   userEdit tField, bullets(2) & "123" & bullets(3), 5
   TestAssert "text pasted in the middle", the hxtText of tField is "bc123def"
   userEdit tField, bullets(1) & "Z" & bullets(2), 2
   TestAssert "selection in the middle typed over", the hxtText of tField is "bZef"
   userEdit tField, bullets(2) & numToCodepoint(0x25CF) & bullets(2), 3
   TestAssert "a bullet can be part of a password", the hxtText of tField is "bZ" & numToCodepoint(0x25CF) & "ef"
   TestAssert "always bullets afterwards", shown(tField) is bullets(5)
end TestPasswordEdits

on TestRevealDelay
   local tField
   makePasswordField
   put the result into tField
   set the hxtRevealDelay of tField to 150
   userEdit tField, "a", empty
   TestAssert "the first letter is readable", shown(tField) is "a"
   userEdit tField, shown(tField) & "b", empty
   TestAssert "the letter just typed is readable, the others are not", shown(tField) is bullets(1) & "b"
   wait 400 milliseconds with messages
   TestAssert "and is a bullet after the delay", shown(tField) is bullets(2)
   TestAssert "password intact", the hxtText of tField is "ab"

   userEdit tField, bullets(2) & "c", empty
   TestAssert "readable again", shown(tField) is bullets(2) & "c"
   dispatch "focusIn" to field "input" of tField
   dispatch "exitField" to field "input" of tField
   TestAssert "leaving the field hides the letter at once", shown(tField) is bullets(3)
end TestRevealDelay

on TestCopyDoesNotLeak
   local tField
   makePasswordField
   put the result into tField
   set the hxtText of tField to "s3cret"
   TestAssert "nothing to read in the field", "s3cret" is not in the text of field "input" of tField
   TestAssert "nor in its styled forms", "s3cret" is not in the htmlText of field "input" of tField

   # This script is in the back, after the library. A key the library lets
   # through arrives here, where it is noted and goes no further, so the
   # clipboard of the machine running the tests is left alone.
   put empty into gPfKeys
   dispatch "copyKey" to field "input" of tField
   dispatch "cutKey" to field "input" of tField
   dispatch "undoKey" to field "input" of tField
   TestAssert "Copy, Cut and Undo do nothing while the password is hidden", gPfKeys is empty
   TestAssert "password untouched", the hxtText of tField is "s3cret"

   set the hxtObscured of tField to false
   dispatch "copyKey" to field "input" of tField
   dispatch "cutKey" to field "input" of tField
   TestAssert "Copy and Cut work while the password is shown", gPfKeys is "copy cut "
   dispatch "undoKey" to field "input" of tField
   TestAssert "Undo never works in a password field", gPfKeys is "copy cut "

   hxtCreateField
   put the result into tField
   put empty into gPfKeys
   dispatch "copyKey" to field "input" of tField
   dispatch "cutKey" to field "input" of tField
   dispatch "undoKey" to field "input" of tField
   TestAssert "a text field copies, cuts and undoes as any field", gPfKeys is "copy cut undo "
end TestCopyDoesNotLeak

on copyKey
   put "copy " after gPfKeys
end copyKey

on cutKey
   put "cut " after gPfKeys
end cutKey

on undoKey
   put "undo " after gPfKeys
end undoKey

on TestCommitMessages
   local tField
   hxtCreateField
   put the result into tField
   set the hxtText of tField to "done"
   dispatch "returnInField" to field "input" of tField
   TestAssert "Return commits", line -1 of gPfCommitted is "done|return"
   TestAssert "Return adds no line", the text of field "input" of tField is "done"
   dispatch "enterInField" to field "input" of tField
   TestAssert "Enter commits", line -1 of gPfCommitted is "done|enter"
   dispatch "closeField" to field "input" of tField
   TestAssert "leaving commits", line -1 of gPfCommitted is "done|leave"

   makePasswordField
   put the result into tField
   set the hxtText of tField to "pw"
   dispatch "returnInField" to field "input" of tField
   TestAssert "a password commits its real text", line -1 of gPfCommitted is "pw|return"
end TestCommitMessages

on TestLayout
   local tField, tSize, tTop
   hxtCreateField "Tall", "20,20,220,48"
   put the result into tField
   put the effective textSize of field "input" of tField into tSize
   put the topMargin of field "input" of tField into tTop
   set the rect of tField to "20,20,300,80"
   TestAssert "text grows with the control", the effective textSize of field "input" of tField is round(tSize / 28 * 60)
   TestAssert "text is moved down to stay centred", the topMargin of field "input" of tField > tTop
   TestAssert "frame fills the control", the rect of graphic "frame" of tField is "20,20,300,80"
   TestAssert "hint lies over the input", the rect of field "hint" of tField is the rect of field "input" of tField

   set the textSize of tField to 20
   dispatch "hxtRefresh" to tField
   TestAssert "a new text size is the control's own", the effective textSize of field "input" of tField is 20
   TestAssert "line height follows the text size", the textHeight of field "input" of tField is 26

   set the textSize of tField to empty
   dispatch "hxtRefresh" to tField
   TestAssert "an inherited text size is followed too", the textHeight of field "input" of tField is round(1.3 * the effective textSize of field "input" of tField)

   set the rect of tField to "20,20,30,25"
   TestAssert "never smaller than it can be used", the width of tField >= 60 and the height of tField >= 22
end TestLayout

on TestColours
   local tField
   hxtCreateField
   put the result into tField
   set the hxtAppearance of tField to "dark"
   TestAssert "dark: light text", item 1 of the foregroundColor of field "input" of tField > 200
   TestAssert "dark: dark inside", item 1 of the backgroundColor of graphic "frame" of tField < 60
   set the hxtAppearance of tField to "light"
   TestAssert "light: dark text", item 1 of the foregroundColor of field "input" of tField < 60
   TestAssert "light: light inside", item 1 of the backgroundColor of graphic "frame" of tField > 200
   set the hxtTextColor of tField to "200,0,0"
   set the hxtPlaceholderColor of tField to "0,0,200"
   set the hxtFillColor of tField to "250,250,210"
   set the hxtBorderColor of tField to "0,120,0"
   TestAssert "text colour", the foregroundColor of field "input" of tField is "200,0,0"
   TestAssert "placeholder colour", the foregroundColor of field "hint" of tField is "0,0,200"
   TestAssert "fill colour", the backgroundColor of graphic "frame" of tField is "250,250,210"
   TestAssert "border colour", the foregroundColor of graphic "frame" of tField is "0,120,0"
   set the hxtTextColor of tField to empty
   TestAssert "empty colour goes back to the default", item 1 of the foregroundColor of field "input" of tField < 60
end TestColours

private command setBadAppearance pField
   set the hxtAppearance of pField to "purple"
end setBadAppearance

on TestValidation
   local tField, tThrew, tError
   hxtCreateField
   put the result into tField
   put false into tThrew
   try
      set the hxtAppearance of tField to "purple"
   catch tError
      put tError begins with "hxtField:" into tThrew
   end try
   TestAssert "a wrong appearance is refused", tThrew
   TestAssert "and leaves the property", the hxtAppearance of tField is "auto"
   put false into tThrew
   try
      set the hxtRevealDelay of tField to "soon"
   catch tError
      put true into tThrew
   end try
   TestAssert "a wrong delay is refused", tThrew
end TestValidation

on TestAnimatedHint
   local tField, tInput
   hxtCreateField
   put the result into tField
   set the hxtAnimated of tField to true
   set the hxtAnimationDuration of tField to 120
   put the rect of field "input" of tField into tInput
   userEdit tField, "a", empty
   TestAssert "hint still on its way out", the visible of field "hint" of tField
   wait 60 milliseconds with messages
   TestAssert "hint moving to the right", the left of field "hint" of tField > item 1 of tInput
   TestAssert "and staying inside the control", the right of field "hint" of tField <= the right of tField
   wait 300 milliseconds with messages
   TestAssert "hint gone when the slide ends", not the visible of field "hint" of tField
   TestAssert "hint back in its place", the rect of field "hint" of tField is tInput
   TestAssert "control keeps its size", the rect of tField is "20,20,200,48"
   userEdit tField, empty, empty
   wait 300 milliseconds with messages
   TestAssert "hint slid back in", the visible of field "hint" of tField and the rect of field "hint" of tField is tInput
end TestAnimatedHint

private function leaves pField, pText
   set the hxtText of pField to pText
   put empty into gPfCommitted
   put empty into gPfInvalid
   dispatch "closeField" to field "input" of pField
   if gPfInvalid is not empty and gPfCommitted is empty then return "invalid"
   if gPfCommitted is not empty and gPfInvalid is empty then return "committed"
   return "both or neither"
end leaves

on TestValidationKinds
   local tField, tThrew, tError, tText
   hxtCreateField
   put the result into tField
   TestAssert "no validation by default", the hxtValidation of tField is "none"
   TestAssert "anything passes without validation", leaves(tField, "any old thing") is "committed"

   set the hxtValidation of tField to "number"
   repeat for each item tText in "12,-3.5,.5,+7,0.25,10."
      TestAssert "a number:" && tText, leaves(tField, tText) is "committed"
   end repeat
   repeat for each item tText in "abc,1e5,12 apples,1.2.3,0x10,-,."
      TestAssert "not a number:" && tText, leaves(tField, tText) is "invalid"
   end repeat
   TestAssert "empty passes unless required", leaves(tField, empty) is "committed"
   set the hxtRequired of tField to true
   TestAssert "empty fails when required", leaves(tField, empty) is "invalid"
   TestAssert "hxtValid says so too", the hxtValid of tField is false
   set the hxtRequired of tField to false

   set the hxtValidation of tField to "integer"
   TestAssert "a whole number", leaves(tField, "-42") is "committed"
   TestAssert "not a whole number", leaves(tField, "4.2") is "invalid"

   set the hxtValidation of tField to "email"
   repeat for each item tText in "stam@example.com,a.b+c@mail.example.co.uk"
      TestAssert "an email address:" && tText, leaves(tField, tText) is "committed"
   end repeat
   repeat for each item tText in "stam,stam@,@example.com,stam@example,a b@example.com,a@b@example.com"
      TestAssert "not an email address:" && tText, leaves(tField, tText) is "invalid"
   end repeat

   set the hxtValidation of tField to "url"
   repeat for each item tText in "https://example.com,http://www.example.co.uk/a/b.html?x=1&y=2#top,HTTPS://Example.COM,ftp://files.example.com/pub,http://localhost:8080/api,http://192.168.1.10:3000,https://user@example.com/,http://[::1]:8080/"
      TestAssert "a url:" && tText, leaves(tField, tText) is "committed"
   end repeat
   repeat for each item tText in "example.com,www.example.com,http://,http://example,https://exa mple.com,mailto:stam@example.com,http:/example.com,https://example.com/a b,https://.com,http://example.com:port"
      TestAssert "not a url:" && tText, leaves(tField, tText) is "invalid"
   end repeat

   set the hxtValidation of tField to "date"
   TestAssert "an ISO date", leaves(tField, "2026-12-24") is "committed"
   TestAssert "a leap day", leaves(tField, "2028-02-29") is "committed"
   TestAssert "no such leap day", leaves(tField, "2027-02-29") is "invalid"
   TestAssert "no such month", leaves(tField, "2026-13-01") is "invalid"
   TestAssert "not a date", leaves(tField, "soon") is "invalid"
   set the hxtDateOrder of tField to "dmy"
   repeat for each item tText in "24/12/2026,24-12-2026,24.12.2026,1/2/2026,24.12.26,2026/12/24,2026.12.24,29-02-2028"
      TestAssert "day first, a date:" && tText, leaves(tField, tText) is "committed"
   end repeat
   repeat for each item tText in "12/24/2026,31.02.2026,24/12-2026,24.12.202,2026,12,1.5,24/12,00/01/2026"
      TestAssert "day first, not a date:" && tText, leaves(tField, tText) is "invalid"
   end repeat
   set the hxtDateOrder of tField to "mdy"
   TestAssert "month first, a date", leaves(tField, "12/24/2026") is "committed"
   TestAssert "month first, not a date", leaves(tField, "24/12/2026") is "invalid"
   TestAssert "month first, dots", leaves(tField, "12.24.2026") is "committed"
   TestAssert "the name of a month", leaves(tField, "Dec 24 2026") is "committed"
   set the hxtDateOrder of tField to "system"
   TestAssert "the system's order is the default", the hxtDateOrder of tField is "system"
   TestAssert "a date either order allows", leaves(tField, "5/6/2026") is "committed"

   set the hxtValidation of tField to "pattern"
   set the hxtPattern of tField to "[A-Z]{2}[0-9]{4}"
   TestAssert "matches the pattern", leaves(tField, "AB1234") is "committed"
   TestAssert "the whole text has to match", leaves(tField, "xAB1234x") is "invalid"
   put false into tThrew
   try
      set the hxtPattern of tField to "(["
   catch tError
      put tError begins with "hxtField:" into tThrew
   end try
   TestAssert "a broken pattern is refused", tThrew
   TestAssert "and the pattern is kept", the hxtPattern of tField is "[A-Z]{2}[0-9]{4}"
   put false into tThrew
   try
      set the hxtValidation of tField to "postcode"
   catch tError
      put true into tThrew
   end try
   TestAssert "an unknown validation is refused", tThrew
end TestValidationKinds

on TestInvalidOutline
   local tField, tBorder
   hxtCreateField
   put the result into tField
   set the hxtAppearance of tField to "light"
   set the hxtValidation of tField to "email"
   put the foregroundColor of graphic "frame" of tField into tBorder
   set the hxtText of tField to "nope"
   TestAssert "text set by script is not checked", the foregroundColor of graphic "frame" of tField is tBorder
   TestAssert "but hxtValid tells", the hxtValid of tField is false
   dispatch "returnInField" to field "input" of tField
   TestAssert "Return on bad text says invalid", line -1 of gPfInvalid begins with "nope|return|Enter an email" and gPfCommitted is empty
   TestAssert "outlined in red", the foregroundColor of graphic "frame" of tField is "215,0,21" and the lineSize of graphic "frame" of tField is 2
   TestAssert "the text stays as typed", the hxtText of tField is "nope"
   userEdit tField, "nope@example.com", empty
   TestAssert "outline goes when the text is changed", the foregroundColor of graphic "frame" of tField is tBorder
   dispatch "returnInField" to field "input" of tField
   TestAssert "good text commits", line -1 of gPfCommitted is "nope@example.com|return"
   set the hxtErrorColor of tField to "255,140,0"
   set the hxtText of tField to "bad"
   dispatch "closeField" to field "input" of tField
   TestAssert "error colour can be set", the foregroundColor of graphic "frame" of tField is "255,140,0"

   # An outlined field keeps its outline until its text passes.
   hxtCreateField
   put the result into tField
   set the hxtAppearance of tField to "light"
   set the hxtValidation of tField to "email"
   put the foregroundColor of graphic "frame" of tField into tBorder
   TestAssert "checks on leaving by default", the hxtValidateWhen of tField is "leave"
   userEdit tField, "st", empty
   TestAssert "nothing is outlined while typing", the foregroundColor of graphic "frame" of tField is tBorder
   dispatch "returnInField" to field "input" of tField
   TestAssert "outlined on Return", the foregroundColor of graphic "frame" of tField is "215,0,21"
   userEdit tField, "stam@", empty
   TestAssert "still wrong, still outlined", the foregroundColor of graphic "frame" of tField is "215,0,21"
   userEdit tField, "stam@example.com", empty
   TestAssert "right at last, outline gone", the foregroundColor of graphic "frame" of tField is tBorder
   userEdit tField, "stam@example", empty
   TestAssert "wrong again while typing is not outlined again", the foregroundColor of graphic "frame" of tField is tBorder
   dispatch "returnInField" to field "input" of tField
   set the hxtText of tField to "a@b.org"
   TestAssert "text set by script that passes clears the outline", the foregroundColor of graphic "frame" of tField is tBorder

   # Checking while typing.
   set the hxtValidateWhen of tField to "typing"
   put empty into gPfInvalid
   userEdit tField, "s", empty
   TestAssert "typing mode: outlined at the first wrong letter", the foregroundColor of graphic "frame" of tField is "215,0,21"
   TestAssert "typing mode: no invalid message while typing", gPfInvalid is empty
   userEdit tField, "s@t.io", empty
   TestAssert "typing mode: cleared when it passes", the foregroundColor of graphic "frame" of tField is tBorder
   userEdit tField, empty, empty
   TestAssert "typing mode: empty and not required is fine", the foregroundColor of graphic "frame" of tField is tBorder
   set the hxtText of tField to "nope"
   TestAssert "typing mode: text set by script is still not checked", the foregroundColor of graphic "frame" of tField is tBorder
   local tThrew, tError
   put false into tThrew
   try
      set the hxtValidateWhen of tField to "sometimes"
   catch tError
      put true into tThrew
   end try
   TestAssert "an unknown hxtValidateWhen is refused", tThrew

   # A required field the user only passes through is not outlined.
   hxtCreateField
   put the result into tField
   set the hxtAppearance of tField to "light"
   set the hxtRequired of tField to true
   put the foregroundColor of graphic "frame" of tField into tBorder
   put empty into gPfInvalid
   dispatch "openField" to field "input" of tField
   dispatch "closeField" to field "input" of tField
   dispatch "exitField" to field "input" of tField
   TestAssert "required and passed through: told", gPfInvalid is not empty
   TestAssert "but not outlined", the foregroundColor of graphic "frame" of tField is not "215,0,21"
   dispatch "openField" to field "input" of tField
   dispatch "returnInField" to field "input" of tField
   TestAssert "Return in an empty required field outlines it", the foregroundColor of graphic "frame" of tField is "215,0,21"

   # A password can be checked too, against its real text.
   makePasswordField
   put the result into tField
   set the hxtValidation of tField to "pattern"
   set the hxtPattern of tField to ".{8,}"
   set the hxtText of tField to "short"
   dispatch "closeField" to field "input" of tField
   TestAssert "a password is checked as its real text", line -1 of gPfInvalid begins with "short|leave|"
   set the hxtText of tField to "long enough"
   TestAssert "eight letters or more pass", the hxtValid of tField
end TestInvalidOutline

on TestValidateAndErrorText
   local tField, tBorder
   hxtCreateField
   put the result into tField
   set the hxtAppearance of tField to "light"
   put the foregroundColor of graphic "frame" of tField into tBorder
   TestAssert "no validation, not required: valid", the hxtValid of tField
   TestAssert "and no error text", the hxtErrorText of tField is empty
   dispatch "hxtValidate" to tField
   TestAssert "hxtValidate says true for it", the result is true
   TestAssert "and does not outline it", the foregroundColor of graphic "frame" of tField is tBorder

   # A required field nobody has typed in.
   set the hxtRequired of tField to true
   TestAssert "required and empty: error text", the hxtErrorText of tField is "This field is required."
   TestAssert "reading it outlines nothing", the foregroundColor of graphic "frame" of tField is tBorder
   put empty into gPfInvalid
   put empty into gPfCommitted
   dispatch "hxtValidate" to tField
   TestAssert "hxtValidate says false", the result is false
   TestAssert "and outlines the control", the foregroundColor of graphic "frame" of tField is "215,0,21" and the lineSize of graphic "frame" of tField is 2
   TestAssert "and sends no message", gPfInvalid is empty and gPfCommitted is empty

   # Text set by script is checked by hxtValidate.
   set the hxtValidation of tField to "email"
   set the hxtText of tField to "nope"
   dispatch "hxtValidate" to tField
   TestAssert "bad text set by script fails", the result is false
   TestAssert "with a reason", the hxtErrorText of tField begins with "Enter an email address"
   set the hxtText of tField to "a@b.org"
   dispatch "hxtValidate" to tField
   TestAssert "good text passes", the result is true
   TestAssert "the outline goes", the foregroundColor of graphic "frame" of tField is tBorder
   TestAssert "and the error text", the hxtErrorText of tField is empty

   # A reason for every kind.
   set the hxtRequired of tField to false
   set the hxtValidation of tField to "number"
   set the hxtText of tField to "x"
   TestAssert "number", the hxtErrorText of tField is "Enter a number."
   set the hxtValidation of tField to "integer"
   TestAssert "integer", the hxtErrorText of tField is "Enter a whole number."
   set the hxtValidation of tField to "url"
   TestAssert "url", the hxtErrorText of tField begins with "Enter a web address"
   set the hxtValidation of tField to "date"
   set the hxtDateOrder of tField to "dmy"
   TestAssert "date, day first", the hxtErrorText of tField is "Enter a date, such as 24/12/2026."
   set the hxtDateOrder of tField to "mdy"
   TestAssert "date, month first", the hxtErrorText of tField is "Enter a date, such as 12/24/2026."
   set the hxtValidation of tField to "pattern"
   set the hxtPattern of tField to "[0-9]+"
   TestAssert "pattern", the hxtErrorText of tField is not empty
   set the hxtText of tField to "42"
   TestAssert "pattern that passes", the hxtErrorText of tField is empty and the hxtValid of tField

   # The reason goes with the message.
   set the hxtValidation of tField to "integer"
   set the hxtText of tField to "1.5"
   put empty into gPfInvalid
   dispatch "returnInField" to field "input" of tField
   TestAssert "hxtTextInvalid carries the reason", line -1 of gPfInvalid is "1.5|return|Enter a whole number."

   # A password is checked as its real text.
   makePasswordField
   put the result into tField
   set the hxtRequired of tField to true
   dispatch "hxtValidate" to tField
   TestAssert "an empty required password fails", the result is false
   set the hxtText of tField to "secret"
   dispatch "hxtValidate" to tField
   TestAssert "a password that is there passes", the result is true
end TestValidateAndErrorText

on TestCornerRadius
   local tField, tThrew, tError
   hxtCreateField
   put the result into tField
   TestAssert "round corners by default", the hxtCornerRadius of tField is 12 and the roundRadius of graphic "frame" of tField is 12
   set the hxtCornerRadius of tField to 0
   TestAssert "zero gives square corners", the roundRadius of graphic "frame" of tField is 0 and the roundRadius of graphic "btn" of tField is 0
   TestAssert "and is read back", the hxtCornerRadius of tField is 0
   set the hxtCornerRadius of tField to 6
   TestAssert "any radius can be set", the roundRadius of graphic "frame" of tField is 6
   dispatch "hxtRefresh" to tField
   TestAssert "it is kept when the control is laid out again", the roundRadius of graphic "frame" of tField is 6
   put false into tThrew
   try
      set the hxtCornerRadius of tField to "round"
   catch tError
      put tError begins with "hxtField:" into tThrew
   end try
   TestAssert "a radius that is not a number is refused", tThrew
   # A control made before there was a setting.
   set the cRadius of tField to empty
   dispatch "hxtRefresh" to tField
   TestAssert "no setting means the default", the hxtCornerRadius of tField is 12 and the roundRadius of graphic "frame" of tField is 12
end TestCornerRadius

on TestAutoScale
   local tField
   hxtCreateField "Scaled", "20,20,220,48"
   put the result into tField
   TestAssert "scales by default", the hxtAutoScale of tField
   TestAssert "text of 13 in a control 28 high", the effective textSize of field "input" of tField is 13
   set the rect of tField to "20,20,220,76"
   TestAssert "twice as high, twice the text", the effective textSize of field "input" of tField is 26
   set the textSize of tField to 20
   dispatch "hxtRefresh" to tField
   TestAssert "a size that is set is kept", the effective textSize of field "input" of tField is 20
   set the rect of tField to "20,20,220,48"
   TestAssert "and is the new proportion", the effective textSize of field "input" of tField is 10
   set the hxtAutoScale of tField to false
   set the rect of tField to "20,20,220,120"
   TestAssert "without scaling the text keeps its size", the effective textSize of field "input" of tField is 10
   set the hxtAutoScale of tField to true
   set the rect of tField to "20,20,220,220"
   TestAssert "scaling again starts from the size it has", the effective textSize of field "input" of tField is 20
end TestAutoScale

on TestIcons
   local tField, tInputLeft, tInputRight, tThrew, tError
   # Before the widget that draws icons is loaded, an icon is refused and
   # nothing is left behind.
   hxtCreateField "No widget"
   put the result into tField
   if "com.livecode.widget.svgpath" is not among the lines of the loadedExtensions then
      put false into tThrew
      try
         set the hxtLeadingIcon of tField to "search"
      catch tError
         put tError begins with "hxtField:" into tThrew
      end try
      TestAssert "an icon without the SVG Icon widget is refused", tThrew and there is not a widget "lead" of tField
   end if
   TestLoadExtension "com.livecode.library.widgetutils"
   TestLoadExtension "com.livecode.library.iconsvg"
   TestLoadExtension "com.livecode.widget.svgpath"
   if "com.livecode.widget.svgpath" is not among the lines of the loadedExtensions then
      TestSkip "icons", "the SVG Icon widget could not be loaded"
      exit TestIcons
   end if
   hxtCreateField "Search", "20,20,220,48"
   put the result into tField
   set the hxtAppearance of tField to "light"
   TestAssert "no icon, no widget", there is not a widget "lead" of tField and the hxtLeadingIcon of tField is empty
   put the left of field "input" of tField into tInputLeft
   put the right of field "input" of tField into tInputRight

   set the hxtLeadingIcon of tField to "search"
   TestAssert "a leading icon is made", there is a widget "lead" of tField
   TestAssert "the name is kept", the hxtLeadingIcon of tField is "search"
   TestAssert "and drawn from its path", the iconPath of widget "lead" of tField is not empty and the iconPath of widget "lead" of tField is not "search"
   TestAssert "eight pixels from the left edge", the left of widget "lead" of tField is 28
   TestAssert "sixteen pixels square", the width of widget "lead" of tField is 16 and the height of widget "lead" of tField is 16
   TestAssert "centred in the height", item 2 of the loc of widget "lead" of tField is item 2 of the loc of tField
   TestAssert "the text starts after it", the left of field "input" of tField > tInputLeft
   TestAssert "hint lies over the input", the rect of field "hint" of tField is the rect of field "input" of tField
   TestAssert "the icon has the secondary colour", the foregroundColor of widget "lead" of tField is "100,100,105"
   set the hxtIconColor of tField to "255,0,0"
   TestAssert "or its own", the foregroundColor of widget "lead" of tField is "255,0,0"

   set the hxtLeadingIconOffset of tField to 12
   TestAssert "the offset can be set", the left of widget "lead" of tField is 32
   set the rect of tField to "20,20,320,76"
   TestAssert "and stays when the control is resized", the left of widget "lead" of tField is 32
   TestAssert "the icon grows with the control", the width of widget "lead" of tField is 32 and the hxtIconSize of tField is 32
   set the hxtIconSize of tField to 20
   TestAssert "an icon size can be set", the width of widget "lead" of tField is 20
   set the rect of tField to "20,20,320,48"
   TestAssert "and is the new proportion", the width of widget "lead" of tField is 10
   set the hxtAutoScale of tField to false
   set the rect of tField to "20,20,320,76"
   TestAssert "without scaling the icon keeps its size", the width of widget "lead" of tField is 10

   set the hxtTrailingIcon of tField to "M0 0L10 0L10 10Z"
   TestAssert "a trailing icon from a path", the iconPath of widget "trail" of tField is "M0 0L10 0L10 10Z"
   TestAssert "eight pixels from the right edge", the right of widget "trail" of tField is 312
   TestAssert "the text ends before it", the right of field "input" of tField <= the left of widget "trail" of tField
   set the hxtTrailingIconOffset of tField to 20
   TestAssert "its offset can be set too", the right of widget "trail" of tField is 300
   set the hxtPassword of tField to true
   TestAssert "in a password field it stands before the eye", the right of widget "trail" of tField is the left of graphic "btn" of tField - 20
   set the hxtPassword of tField to false

   put empty into gPfIcons
   dispatch "mouseUp" to widget "lead" of tField with 1
   dispatch "mouseUp" to widget "trail" of tField with 1
   TestAssert "clicks are told", gPfIcons is "lead" & return & "trail" & return
   put empty into gPfIcons
   dispatch "mouseUp" to widget "lead" of tField with 3
   TestAssert "a right click is not", gPfIcons is empty

   set the hxtLeadingIcon of tField to empty
   TestAssert "an icon can be taken away", there is not a widget "lead" of tField and the hxtLeadingIcon of tField is empty
   TestAssert "the text goes back to the edge", the left of field "input" of tField is tInputLeft
   put false into tThrew
   try
      set the hxtLeadingIcon of tField to "no such icon"
   catch tError
      put tError begins with "hxtField:" into tThrew
   end try
   TestAssert "what is neither a name nor a path is refused", tThrew
   TestAssert "and leaves no icon behind", there is not a widget "lead" of tField and the hxtLeadingIcon of tField is empty
   put false into tThrew
   try
      set the hxtTrailingIcon of tField to "no such icon"
   catch tError
      put true into tThrew
   end try
   TestAssert "an icon that was there is kept", tThrew and the hxtTrailingIcon of tField is "M0 0L10 0L10 10Z" and the iconPath of widget "trail" of tField is "M0 0L10 0L10 10Z"
   put false into tThrew
   try
      set the hxtIconSize of tField to "big"
   catch tError
      put tError begins with "hxtField:" into tThrew
   end try
   TestAssert "an icon size that is not a number is refused", tThrew
end TestIcons
