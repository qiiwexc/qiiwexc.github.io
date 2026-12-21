# Whether a folder belongs to the administrators, which only an elevated process can give one
function Test-AdministratorOwned {
    param(
        [Parameter(Position = 0, Mandatory)][String]$Path
    )

    return (Get-Acl -LiteralPath $Path -ErrorAction Stop).GetOwner([Security.Principal.SecurityIdentifier]).Value -eq 'S-1-5-32-544'
}


# The app's own folder, in which downloads are checked and from which they are started, elevated. Only the system and
# administrators may write to it: a program running as the user, without elevation, could otherwise swap a file between
# the check and the start. Users may read it, as some tools start a part of themselves without elevation
function Initialize-AppDirectory {
    if (-not (Test-Path -LiteralPath $PATH_APP_DIR)) {
        # In SDDL: owned by the administrators (BA) and inheriting nothing (P), with full access for the system (SY) and
        # the administrators, and read access for users (BU). An owner may change the permissions of what it owns, and a
        # file can end up owned by the user rather than by the administrators, so owners (OW) are given read access only
        Set-Variable -Option Constant Security ([Security.AccessControl.DirectorySecurity]::new())
        $Security.SetSecurityDescriptorSddlForm('O:BAD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)(A;OICI;FRFX;;;BU)(A;OICI;FRFX;;;OW)')

        # Created with the permissions in place, rather than given them afterwards
        $Null = [IO.Directory]::CreateDirectory($PATH_APP_DIR, $Security)
    }

    if (-not (Test-AdministratorOwned $PATH_APP_DIR)) {
        throw "'$PATH_APP_DIR' was created by another program"
    }
}
