# Choose whether the backdrop covers all monitors or only one

The new global property `the backdropScope` controls which screens the
backdrop covers. Set it to "all", the default, for every connected screen,
to "main" for the main screen only, or to the number of a screen. If the backdrop is showing, the change
takes effect immediately.

In the IDE, use **View > Backdrop On All Monitors**. If it is off, the
backdrop covers only the monitor the menubar is on, and follows the menubar if
it is moved to another one. The choice is remembered between sessions.

On macOS, turning off the backdrop while the `raiseWindows` is true no longer
leaves it showing on the additional monitors.
