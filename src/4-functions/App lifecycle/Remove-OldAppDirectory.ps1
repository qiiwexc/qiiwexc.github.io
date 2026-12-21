# Removes the app folders that earlier runs left behind. The tools started from one outlive the app, so a folder that is
# still in use stays until a later start, as does that of a copy of the app running in another user's session: its
# process ID is in the name (PATH_APP_DIR)
function Remove-OldAppDirectory {
    try {
        Set-Variable -Option Constant Folders ([IO.DirectoryInfo[]]@(
                Get-ChildItem -LiteralPath (Split-Path -Parent $PATH_APP_DIR) -Directory -Filter 'qiiwexc_*' -ErrorAction Stop |
                    Where-Object { $_.Name -match '^qiiwexc_\d+_[0-9a-f]{12}$' -and $_.FullName -ne $PATH_APP_DIR }
            ))

        if ($Folders.Count -eq 0) {
            return
        }

        Set-Variable -Option Constant Processes ([Object[]]@(Get-CimInstance -ClassName Win32_Process -Property ProcessId, ExecutablePath, CommandLine -ErrorAction Stop))

        foreach ($Folder in $Folders) {
            [String]$Name = $Folder.Name
            [String]$ProcessId = $Name.Split('_')[1]
            if ($Processes | Where-Object { "$($_.ProcessId)" -eq $ProcessId -or "$($_.ExecutablePath) $($_.CommandLine)".Contains($Name) }) {
                continue
            }

            # Any user may create a folder of that name here, with links in it to lead the removal elsewhere
            if (Test-AdministratorOwned $Folder.FullName) {
                Remove-Directory $Folder.FullName -Silent
            }
        }
    } catch {
        Write-LogDebug "Failed to remove the folders of earlier runs: $_"
    }
}
