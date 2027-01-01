# The externalCommands lists the commands of externals that use UTF-8

Commands that an external declares as UTF-8, such as revDB's
`revExecuteSQL` and `revCloseDatabase`, were listed in a stack's
`externalFunctions` instead of its `externalCommands`. They are now
listed in the `externalCommands`. Calling them has not changed.
