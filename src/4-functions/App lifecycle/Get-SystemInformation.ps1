function Get-SystemInformation {
    Write-LogInfo 'Current system information:'

    Set-Variable -Option Constant LogIndentLevel ([Int]1)

    Set-Variable -Option Constant Motherboard ([PSObject](Get-CimInstance -ClassName Win32_BaseBoard | Select-Object -Property Manufacturer, Product))
    Write-LogInfo "Motherboard: $($Motherboard.Manufacturer) $($Motherboard.Product)" $LogIndentLevel

    Set-Variable -Option Constant BIOS ([PSObject](Get-CimInstance -ClassName CIM_BIOSElement | Select-Object -Property Manufacturer, Name, ReleaseDate))
    Write-LogInfo "BIOS: $($BIOS.Manufacturer) $($BIOS.Name) (release date: $($BIOS.ReleaseDate))" $LogIndentLevel

    Write-LogInfo "Operating system: $($OPERATING_SYSTEM.Caption)" $LogIndentLevel

    # Windows 10 before 20H2, LTSC 2019 among them, has no DisplayVersion: its release is in ReleaseId, which later ones
    # keep at '2009'
    Set-Variable -Option Constant CurrentVersion ([PSObject](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' | Select-Object -Property DisplayVersion, ReleaseId))
    if ($CurrentVersion.DisplayVersion) {
        Set-Variable -Option Constant WindowsRelease ([String]$CurrentVersion.DisplayVersion)
    } else {
        Set-Variable -Option Constant WindowsRelease ([String]$CurrentVersion.ReleaseId)
    }

    Write-LogInfo "OS release: v$WindowsRelease" $LogIndentLevel
    Write-LogInfo "Build number: $($OPERATING_SYSTEM.Version)" $LogIndentLevel
    Write-LogInfo "OS architecture: $($OPERATING_SYSTEM.OSArchitecture)" $LogIndentLevel
    Write-LogInfo "OS language: $SYSTEM_LANGUAGE" $LogIndentLevel

    Set-Variable -Option Constant AppUser ([String][Security.Principal.WindowsIdentity]::GetCurrent().Name)
    Write-LogInfo "User: $AppUser" $LogIndentLevel

    # Everything written for the current user (HKCU, AppData, app configurations) goes to the account the
    # app runs as, so an elevation with another account's credentials leaves the signed-in user untouched
    Set-Variable -Option Constant SignedInUser ([String](Get-SignedInUser))
    if ($SignedInUser -and $SignedInUser -ne $AppUser) {
        Write-LogWarning "The app runs as '$AppUser', not as the signed-in user '$SignedInUser'"
        Write-LogWarning "Per-user settings and app configurations will be applied to '$AppUser' instead"
    }

    [String]$OfficeVersion = ''
    [String]$OfficeInstallType = ''

    Set-Variable -Option Constant WordRegPath ([String]'Registry::HKEY_CLASSES_ROOT\Word.Application\CurVer')
    if (Test-Path $WordRegPath) {
        Set-Variable -Option Constant WordPath ([PSObject](Get-ItemProperty $WordRegPath))
        $OfficeVersion = [String]($WordPath.'(default)' -replace '\D+', '')

        if (Test-Path $PATH_OFFICE_C2R_CLIENT_EXE) {
            $OfficeInstallType = 'C2R'
        } else {
            $OfficeInstallType = 'MSI'
        }
    }

    [String]$OfficeYear = ''

    switch ($OfficeVersion) {
        16 { $OfficeYear = '2016 / 2019 / 2021 / 2024' }
        15 { $OfficeYear = '2013' }
        14 { $OfficeYear = '2010' }
        12 { $OfficeYear = '2007' }
    }

    if ($OfficeYear) {
        Set-Variable -Option Constant OfficeName ([String]"Microsoft Office $OfficeYear")
    } else {
        Set-Variable -Option Constant OfficeName ([String]'Unknown version or not installed')
    }

    Write-LogInfo "Office version: $OfficeName" $LogIndentLevel

    if ($OfficeInstallType) {
        Write-LogInfo "Office installation type: $OfficeInstallType" $LogIndentLevel
    }
}
