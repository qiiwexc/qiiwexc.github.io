function New-BatchScript {
    param(
        [Parameter(Position = 0, Mandatory)][String]$ProjectName,
        [Parameter(Position = 1, Mandatory)][String]$Ps1File,
        [Parameter(Position = 2, Mandatory)][String]$BatchFile,
        [Parameter(Position = 3, Mandatory)][String]$VmPath
    )

    New-Activity 'Building batch script'

    Set-Variable -Option Constant PowerShellLines ([String](Read-TextFile $Ps1File))

    # Paths reach PowerShell through environment variables rather than being pasted into the command
    # text, where an apostrophe (C:\Users\O'Brien) or a parenthesis would break the quoting.
    # The working directory is the folder of this file, not the current directory, which is
    # C:\Windows\System32 when the file is started with "Run as administrator".
    # cmd reads the file as it goes, from where it left off, and the updater replaces it while the app runs. So nothing
    # may be read once the app has exited: the exit is part of the block, which cmd has read as a whole by then. After
    # an 'else' it runs for that branch only, and the line below it ends the other, dev mode, which never updates.
    # MIGRATION: the launcher of v26.12.18 and older has no exit. Replaced by this one, it reads on from the byte after
    # its own closing parenthesis and line break, where it finds ' exit /b'. So nothing before the exit may change in
    # length until every installed copy has self-updated past v26.12.18; New-BatchScript.Tests.ps1 checks the position
    Set-Variable -Option Constant BatchLines (
        [String]("@echo off

set `"psfile=%temp%\$ProjectName.ps1`"
set `"batfile=%~f0`"
set `"workdir=%~dp0`"

powershell -NoProfile -ExecutionPolicy Bypass -Command `"Get-Content -LiteralPath `$env:batfile -Encoding UTF8 | Where-Object { `$_.StartsWith('::') } | ForEach-Object { `$_.Substring(2) } | Set-Content -LiteralPath `$env:psfile -Encoding UTF8`"

if `"%~1`"==`"Debug`" (
    powershell -NoProfile -ExecutionPolicy Bypass -Command `"& `$env:psfile -WorkingDirectory `$env:workdir.TrimEnd('\') -DevMode`"
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -Command `"& `$env:psfile -WorkingDirectory `$env:workdir.TrimEnd('\')`"
) & exit /b
exit /b

::$($PowerShellLines.Replace("`n", "`n::"))"
        )
    )

    # CRLF, the line ending cmd.exe expects: with LF it can miss a label that a goto or a call jumps to
    Write-LogInfo "Writing batch file $BatchFile"
    Write-TextFile $BatchFile $BatchLines -Normalize -CrLf
    Copy-Item $BatchFile "$VmPath\$ProjectName.bat"

    Write-ActivityCompleted
}
