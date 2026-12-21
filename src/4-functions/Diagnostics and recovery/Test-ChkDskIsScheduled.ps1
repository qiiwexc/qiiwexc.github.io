# Whether Windows checks the system drive at the next restart. chkdsk adds such a check to the programs that run before
# Windows starts, as 'autocheck autochk /r \??\C:', beside the 'autocheck autochk *' that is always there
function Test-ChkDskIsScheduled {
    Set-Variable -Option Constant BootPrograms ([String[]]@(Get-ItemPropertyValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name 'BootExecute' -ErrorAction Stop))

    return @($BootPrograms -match "\bautochk\s.*\\\?\?\\$([Regex]::Escape($env:SystemDrive))").Count -gt 0
}
