function New-UnattendedBase {
    param(
        [Parameter(Position = 0, Mandatory)][String]$TemplatesPath,
        [Parameter(Position = 1, Mandatory)][String]$BaseFile
    )

    Set-Variable -Option Constant TemplateFile ([String]"$TemplatesPath\autounattend.xml")

    Set-Variable -Option Constant ConfigFiles ([String]'</ExtractScript>
    <File path="C:\Windows\Setup\AppAssociations.xml">
{CONFIG_APP_ASSOCIATIONS}
    </File>
    <File path="C:\Users\Default\AppData\Roaming\AnyDesk\user.conf">
{CONFIG_ANYDESK}
    </File>
    <File path="C:\Users\Default\AppData\Roaming\vlc\vlcrc">
{CONFIG_VLC}
    </File>
    <File path="C:\Users\Default\AppData\Local\Microsoft\Windows\TaskManager\settings.json">
{CONFIG_TASK_MANAGER_LOCALIZED}
    </File>
    <File path="C:\Users\Default\AppData\Roaming\qBittorrent\qBittorrent.ini">
{CONFIG_QBITTORRENT}
{CONFIG_QBITTORRENT_LOCALIZED}
    </File>'
    )

    # On Windows 11 with KB5132061 or later one key may not be enough for the classic context menu: the unattend
    # generator writes only the first, so the second is added here
    Set-Variable -Option Constant ContextMenuKey ([String]'reg.exe add "HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32" /ve /f;')
    Set-Variable -Option Constant ContextMenuKeys ([String]"$ContextMenuKey
    reg.exe add `"HKCU\Software\Classes\CLSID\{51668040-5e31-4023-bbe3-149163bd80f1}\InprocServer32`" /ve /f;"
    )

    Set-Variable -Option Constant StringReplacementMap ([ordered]@{
            "`t"                                                       = '  '
            '</ExtractScript>'                                         = $ConfigFiles
            'C:\Windows\Setup\Scripts\'                                = 'C:\Windows\Setup\'
            'HideOnlineAccountScreens>false</HideOnlineAccountScreens' = 'HideOnlineAccountScreens>true</HideOnlineAccountScreens'
            $ContextMenuKey                                            = $ContextMenuKeys
        }
    )

    Set-Variable -Option Constant RegexReplacementMap ([ordered]@{
            'RemovePackage\.ps1">\s*\$selectors\s*=\s*@\(\s*([\s\S]*?)\s*\);' = "RemovePackage.ps1`">`n`$selectors = @({APP_REMOVAL_LIST});"
        }
    )

    [String]$Content = Read-TextFile $TemplateFile

    # Every replacement but the tab one must find its anchor: a template regenerated with a newer unattend
    # generator can rename what they match, and one that silently stops matching ships the generator's
    # defaults instead of these settings
    foreach ($Replacement in $StringReplacementMap.GetEnumerator()) {
        if ($Replacement.Key -ne "`t" -and -not $Content.Contains($Replacement.Key)) {
            throw "$TemplateFile no longer contains '$($Replacement.Key)' - update New-UnattendedBase to match the template"
        }
        $Content = $Content.Replace($Replacement.Key, $Replacement.Value)
    }

    foreach ($Replacement in $RegexReplacementMap.GetEnumerator()) {
        if ([Regex]::Matches($Content, $Replacement.Key).Count -ne 1) {
            throw "$TemplateFile no longer matches '$($Replacement.Key)' exactly once - update New-UnattendedBase to match the template"
        }
        $Content = $Content -replace $Replacement.Key, $Replacement.Value
    }

    # The XML declaration must be the very first thing in the document, so the version comment follows it
    Set-Variable -Option Constant VersionComment ([String]'<!-- Version: {VERSION} -->')
    if ($Content -match '^<\?xml[^>]*\?>') {
        $Content = $Content.Insert($Matches[0].Length, "`n$VersionComment")
    } else {
        $Content = "$VersionComment`n$Content"
    }

    Write-TextFile $BaseFile $Content -Normalize
}
