function Invoke-CustomCommand {
    param(
        [Parameter(Position = 0, Mandatory)][String]$Command,
        [Switch]$Elevated,
        [Switch]$HideWindow
    )

    if ($Elevated) {
        Set-Variable -Option Constant Verb ([String]'RunAs')
    } else {
        Set-Variable -Option Constant Verb ([String]'Open')
    }

    if ($HideWindow) {
        Set-Variable -Option Constant WindowStyle ([String]'Hidden')
    } else {
        Set-Variable -Option Constant WindowStyle ([String]'Normal')
    }

    # Without the user's profile, a script of theirs that would run ahead of the command, elevated as this process is
    Start-Process "$PATH_SYSTEM_32\WindowsPowerShell\v1.0\powershell.exe" "-NoProfile -Command $Command" -Verb $Verb -WindowStyle $WindowStyle -ErrorAction Stop
}
