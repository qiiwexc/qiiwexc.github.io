# Moves a file or a folder from the app's own folder to its place in one of the user's. Copied rather than moved: a move
# within a drive keeps the permissions of the app's folder, under which the user could not change the item, and a folder
# cannot be moved to another drive at all. The copy is made beside its destination first, so that one that fails midway
# replaces nothing. A folder replaces no other: what is at its destination has to be removed first
function Move-OutOfAppDirectory {
    param(
        [Parameter(Position = 0, Mandatory)][String]$Path,
        [Parameter(Position = 1, Mandatory)][String]$Destination
    )

    Set-Variable -Option Constant PartialPath ([String]"$Destination.partial")

    # Left by a copy that was interrupted
    if (Test-Path -LiteralPath $PartialPath) {
        Remove-Item -LiteralPath $PartialPath -Recurse -Force -ErrorAction Stop
    }

    try {
        Copy-Item -LiteralPath $Path -Destination $PartialPath -Recurse -Force -ErrorAction Stop
        Move-Item -LiteralPath $PartialPath -Destination $Destination -Force -ErrorAction Stop
    } catch {
        Remove-Item -LiteralPath $PartialPath -Recurse -Force -ErrorAction Ignore
        throw
    }

    Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction Ignore
}
