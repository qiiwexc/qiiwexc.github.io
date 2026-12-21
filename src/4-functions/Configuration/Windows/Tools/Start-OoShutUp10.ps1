function Start-OoShutUp10 {
    param(
        [Switch]$Execute,
        [Switch]$Personalization,
        [Switch]$Silent
    )

    Write-LogInfo 'Starting OOShutUp10++ utility...'

    if (Test-WindowsDebloatIsRunning) {
        Write-LogWarning 'Windows debloat utility is running, which may interfere with the OOShutUp10++ utility'
        Write-LogWarning 'Repeat the attempt after Windows debloat utility has finished running'
        return
    }

    [String]$Params = ''

    try {
        if ($Execute) {
            Set-Variable -Option Constant TargetPath ([String]$PATH_OOSHUTUP10)
        } else {
            Set-Variable -Option Constant TargetPath ([String]$PATH_WORKING_DIR)
        }

        Set-Variable -Option Constant ConfigFile ([String]"$TargetPath\ooshutup10.cfg")

        New-Directory $TargetPath

        if ($Personalization) {
            Set-Variable -Option Constant Configuration ([String]$CONFIG_OOSHUTUP10_PERSONALIZATION)
        } else {
            Set-Variable -Option Constant Configuration ([String]$CONFIG_OOSHUTUP10_BASE)
        }

        Write-Utf8File $ConfigFile $Configuration

        if ($Execute -and $Silent) {
            $Params = $ConfigFile
        }
    } catch {
        Write-LogWarning "Failed to initialize OOShutUp10++ configuration: $_"
    }

    # Saved under the name the unversioned download has, which is the process name Test-OOShutUp10IsRunning looks for
    Start-DownloadUnzipAndRun '{URL_OOSHUTUP10}' -FileName 'OOSU10.exe' -Sha256 '{SHA256_OOSHUTUP10}' -Execute:$Execute -Params $Params
}
