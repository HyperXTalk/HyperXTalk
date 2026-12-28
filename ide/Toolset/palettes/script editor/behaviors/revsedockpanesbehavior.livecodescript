script "revSEDockPanesBehavior"
/*
Docked layout: the Script Editor's bottom area (Errors, Variables,
Documentation, Breakpoints, Search Results) as a pane of its own.

The dock library makes a stack, "revSEDockPanes", holding copies of the
template editor's "Pane Tabs" and "Panes" groups and its "Templates" card, and
gives it this behaviour. The stack is a substack of the Script Editor's main
stack, as the editors are, so the panes still find the editor's shared
utilities (preferences, icons) through the message path.

What the panes used to get from the editor window they were part of, they now
get from here: each handler below passes the call on to the editor in use
(revIDEDockCurrentEditor), and gives a harmless answer when no editor is open.
A call that goes to a place in a script opens or shows the editor first.

While this pane is in use, every editor sends what it has for its bottom area
here instead (sePanes, sePaneTabs and sePane in the editor's stack behaviour)
and hides its own.
*/

constant kTabsHeight = 23
constant kHideWidth = 26

################################################################################
# Setting up and laying out
################################################################################

/**
Sent once by the dock library when it has made the stack.
*/
command dockPanesInitialize
   lock screen
   set the behavior of group "Variables" of group "Panes" of card "Main" of me to the long id of stack revIDEScriptEditorBehavior("variablespane")
   set the behavior of group "Documentation" of group "Panes" of card "Main" of me to the long id of stack revIDEScriptEditorBehavior("documentationpane")
   set the behavior of group "Breakpoints" of group "Panes" of card "Main" of me to the long id of stack revIDEScriptEditorBehavior("breakpointpane")
   set the behavior of group "Errors" of group "Panes" of card "Main" of me to the long id of stack revIDEScriptEditorBehavior("errorspane")
   set the behavior of field "Filter" of group "Variables" of group "Panes" of card "Main" of me to the long id of stack revIDEScriptEditorBehavior("filterfield")
   set the behavior of button "Show Globals" of group "Variables" of group "Panes" of card "Main" of me to the long id of stack revIDEScriptEditorBehavior("variablescheckbox")
   set the behavior of button "Show Environment Vars" of group "Variables" of group "Panes" of card "Main" of me to the long id of stack revIDEScriptEditorBehavior("variablescheckbox")

   dockPanesApplyAppearance
   dockPanesLayout

   local tPane
   repeat for each item tPane in seAvailablePanes()
      call "paneCloseControl" to group tPane of group "Panes" of card "Main" of me
      call "paneOpenControl" to group tPane of group "Panes" of card "Main" of me
   end repeat

   local tLast
   put sePrefGet("edit,lastSelectedPane") into tLast
   if tLast is not among the items of seVisiblePanes() then
      put item 1 of seVisiblePanes() into tLast
   end if
   call "setCurrentTab tLast" to group "Pane Tabs" of card "Main" of me
   unlock screen
end dockPanesInitialize

/**
Fits the tabs and the panes to the stack. Sent by the dock library when it
has placed the stack, and on resizeStack.
*/
command dockPanesLayout
   local tWidth, tHeight
   put the width of me into tWidth
   put the height of me into tHeight
   lock screen
   set the rect of group "Pane Tabs" of card "Main" of me to 0, 0, max(tWidth - kHideWidth, 10), kTabsHeight
   set the rect of group "Panes" of card "Main" of me to 0, kTabsHeight, tWidth, max(tHeight, kTabsHeight + 10)
   if there is a button "dockPanesHide" of card "Main" of me then
      set the rect of button "dockPanesHide" of card "Main" of me to tWidth - kHideWidth, 1, tWidth - 2, kTabsHeight - 1
   end if
   send "resize" to group "Pane Tabs" of card "Main" of me
   send "resize" to group "Panes" of card "Main" of me
   unlock screen
end dockPanesLayout

command dockPanesApplyAppearance
   if the platform is "MacOS" then
      set the backgroundColor of me to the systemWindowColor
      set the foregroundColor of me to the systemTextColor
   end if
end dockPanesApplyAppearance

on resizeStack
   dockPanesLayout
end resizeStack

on systemAppearanceChanged
   dockPanesApplyAppearance
   send "refreshCurrentPane" to group "Panes" of card "Main" of me
   pass systemAppearanceChanged
end systemAppearanceChanged

on mouseUp
   if the short name of the target is "dockPanesHide" then
      revIDEDockToggleScriptPanes
   else
      pass mouseUp
   end if
end mouseUp

# The IDE sends this to the current card of its stacks now and then.
command revUpdatePalette
end revUpdatePalette

# The panes ask their window to make room for them (expandCurrentPane, and
# the editor's own resizing). Here that only means fitting them again; the
# height of the pane is the dock library's to decide.
command actionResizeStack
   dockPanesLayout
end actionResizeStack

command seResizeCardBottom
   dockPanesLayout
end seResizeCardBottom

function seStackId
   return the long id of me
end seStackId

################################################################################
# What the panes ask of their editor
################################################################################

# The long id of the editor to pass a call on to, or empty.
private function paneEditor
   local tEditor
   put revIDEDockCurrentEditor() into tEditor
   if tEditor is empty then return empty
   return the long id of stack tEditor
end paneEditor

# As paneEditor, but opens an editor on pObject if there is none.
private function paneEditorFor pObject
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty and pObject is not empty and exists(pObject) then
      revIDEEditScriptOfObject pObject
      put paneEditor() into tEditor
   end if
   return tEditor
end paneEditorFor

function seAvailablePanes
   return "Errors,Variables,Documentation,Breakpoints,Search Results"
end seAvailablePanes

function seVisiblePanes
   local tPreferedList
   put sePrefGet("panes,visiblelist") into tPreferedList
   if tPreferedList is empty then
      return seAvailablePanes()
   end if
   return tPreferedList
end seVisiblePanes

function seErrorDescription pType, pError
   return revIDELookupError(pType, pError)
end seErrorDescription

function seBreakpointDisplayInformation pObject, pLine
   local tEditor
   put paneEditor() into tEditor
   if tEditor is not empty then
      dispatch function "seBreakpointDisplayInformation" to tEditor with pObject, pLine
      return the result
   end if
   if not revDebuggerEnabled() then
      return ("inactive" & return & "false" & return & "this breakpoint will not trigger because script debug mode is currently turned off")
   end if
   return ("active" & return & "true" & return & empty)
end seBreakpointDisplayInformation

function seGetDebugContext
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty then return empty
   dispatch function "seGetDebugContext" to tEditor
   return the result
end seGetDebugContext

function seGetSelectedDebugContext
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty then return empty
   dispatch function "seGetSelectedDebugContext" to tEditor
   return the result
end seGetSelectedDebugContext

function seDebugContexts
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty then return empty
   dispatch function "seDebugContexts" to tEditor
   return the result
end seDebugContexts

on seSetDebugContext pContext
   local tEditor
   put paneEditor() into tEditor
   if tEditor is not empty then
      dispatch "seSetDebugContext" to tEditor with pContext
   end if
end seSetDebugContext

command revSEGetMode
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty then return "edit"
   dispatch "revSEGetMode" to tEditor
   return the result
end revSEGetMode

command revSEGetCurrentObject
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty then return empty
   dispatch "revSEGetCurrentObject" to tEditor
   return the result
end revSEGetCurrentObject

command revSEGetTargetObjects
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty then return empty
   dispatch "revSEGetTargetObjects" to tEditor
   return the result
end revSEGetTargetObjects

command revSEUpdate pPrefsChanged
   local tEditor
   put paneEditor() into tEditor
   if tEditor is not empty then
      dispatch "revSEUpdate" to tEditor with pPrefsChanged
   else
      send "refreshCurrentPane" to group "Panes" of card "Main" of me
   end if
end revSEUpdate

command revSEAddTargetObject pObject
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty then
      # Opening an editor on the object adds it.
      get paneEditorFor(pObject)
   else
      dispatch "revSEAddTargetObject" to tEditor with pObject
   end if
end revSEAddTargetObject

command revSESetCurrentObject pObject, pStartingLine, pDontSendCallbacks
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty then
      get paneEditorFor(pObject)
   else
      dispatch "revSESetCurrentObject" to tEditor with pObject, pStartingLine, pDontSendCallbacks
   end if
   revIDEDockShowScriptEditor
end revSESetCurrentObject

command revSEGoExecutionPoint pObject, pLine, pHighlight, pOpenIfNeeded
   local tEditor
   put paneEditorFor(pObject) into tEditor
   if tEditor is not empty then
      dispatch "revSEGoExecutionPoint" to tEditor with pObject, pLine, pHighlight, pOpenIfNeeded
   end if
   revIDEDockShowScriptEditor
end revSEGoExecutionPoint

command revSEMarkText pStart, pEnd
   local tEditor
   put paneEditor() into tEditor
   if tEditor is not empty then
      dispatch "revSEMarkText" to tEditor with pStart, pEnd
   end if
end revSEMarkText

command seNewBreakpointDialog pType
   local tEditor
   put paneEditor() into tEditor
   if tEditor is empty then
      beep
   else
      dispatch "seNewBreakpointDialog" to tEditor with pType
   end if
end seNewBreakpointDialog

command seEditBreakpointDialog pType, pLine, pVariable, pHandler, pCondition, pObject
   local tEditor
   put paneEditorFor(pObject) into tEditor
   if tEditor is empty then
      beep
   else
      dispatch "seEditBreakpointDialog" to tEditor with pType, pLine, pVariable, pHandler, pCondition, pObject
   end if
end seEditBreakpointDialog
