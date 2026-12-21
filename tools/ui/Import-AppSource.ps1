#Requires -Version 5

# Runs the app's source as the bundle does, up to the entry point, which it leaves to the caller as ENTRY_POINT_FILES:
# whoever builds the window without starting the app has to change something first. Dot-source it, so that the app's
# functions and constants land in the caller's scope, and in a process started for it, as the constants and types cannot
# be defined twice in one session

param(
    [Parameter(Mandatory)][String]$SourcePath,
    [Parameter(Mandatory)][String]$AppFolder
)

if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne [Threading.ApartmentState]::STA) {
    throw 'WPF needs an STA thread: run this script with powershell -STA'
}

. "$PSScriptRoot\..\build\Get-SourceFiles.ps1"

# What the parameter block, the version and the elevation provide in the bundle, which are not run here.
# Read by the source below: dev mode keeps the console window from being hidden
Set-Variable WorkingDirectory ([String]$AppFolder)
Set-Variable DevMode ([Switch]$True)
Set-Variable -Option Constant VERSION ([Version]'0.0')

Set-Variable -Option Constant SkippedFiles ([String[]]@('0 Parameters.ps1', '1 Version.ps1', '2 Start elevated.ps1'))
Set-Variable -Option Constant AppFiles ([IO.FileInfo[]]@(Get-SourceFiles $SourcePath | Where-Object { $_.Extension -eq '.ps1' }))
Set-Variable -Option Constant ENTRY_POINT_FILES ([IO.FileInfo[]]@($AppFiles | Where-Object { $_.Directory.Name -eq '5-interface' }))

foreach ($File in $AppFiles) {
    if ($File.Directory.Name -eq '5-interface' -or ($File.Directory.Name -eq '0-init' -and $File.Name -in $SkippedFiles)) {
        continue
    }

    . ([ScriptBlock]::Create([IO.File]::ReadAllText($File.FullName)))
}
