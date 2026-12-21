# The entry point shows the window inside a 'try', where PowerShell raises an error of a window's handler rather than
# printing it: one that nothing catches ends ShowDialog, and the app with it, without a word. A handler of a timer catches
# its own, as WPF does not start a timer again after a tick that failed; Add-UnhandledErrorHandler catches the rest

function Write-UnhandledError {
    param(
        [Parameter(Position = 0, Mandatory)][String]$Message
    )

    # The log may be what failed, and an error from here would close the window after all
    try {
        Write-LogError "Unexpected error: $Message"
    } catch {
        Write-Host "Unexpected error: $Message ($_)"
    }
}


function Add-UnhandledErrorHandler {
    param(
        [Parameter(Position = 0, Mandatory)][Windows.Threading.Dispatcher]$Dispatcher
    )

    $Dispatcher.Add_UnhandledException( {
            $args[1].Handled = $True
            Write-UnhandledError $args[1].Exception.Message
        } )
}
