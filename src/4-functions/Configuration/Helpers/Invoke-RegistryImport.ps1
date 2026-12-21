function Invoke-RegistryImport {
    param(
        [Parameter(Position = 0, Mandatory)][String]$Path
    )

    # Unlike 'regedit /s', reg.exe reports a failed import through its exit code. '/reg:64' keeps the 64-bit view
    # regedit writes to, even from a 32-bit PowerShell
    return Invoke-RegCommand @('import', "`"$Path`"", '/reg:64')
}
