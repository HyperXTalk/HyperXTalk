# Choose whether the backdrop covers all monitors or only the main one

The new global property `the backdropScope` controls which screens the
backdrop covers. Set it to "all", the default, for every connected screen or
to "main" for the main screen only. If the backdrop is showing, the change
takes effect immediately.

In the IDE, use **View > Backdrop On All Monitors**. The choice is remembered
between sessions.

On macOS, turning off the backdrop while the `raiseWindows` is true no longer
leaves it showing on the additional monitors.
