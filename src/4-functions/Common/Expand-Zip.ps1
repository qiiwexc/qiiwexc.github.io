function Expand-Zip {
    param(
        [Parameter(Position = 0, Mandatory)][String]$ZipPath,
        [Switch]$Temp
    )

    Write-ActivityProgress 65 "Extracting '$ZipPath'..."

    if (-not (Test-Path -LiteralPath $ZipPath)) {
        throw "Archive not found: $ZipPath"
    }

    Set-Variable -Option Constant ZipName ([String](Split-Path -Leaf $ZipPath -ErrorAction Stop))
    Set-Variable -Option Constant ExtractionPath ([String]($ZipPath -replace '\.[^.]+$', ''))
    Set-Variable -Option Constant ExtractionDir ([String](Split-Path -Leaf $ExtractionPath -ErrorAction Stop))

    if ($Temp) {
        Set-Variable -Option Constant TargetPath ([String]$PATH_APP_DIR)
    } else {
        Set-Variable -Option Constant TargetPath ([String]$PATH_WORKING_DIR)
    }

    Set-Variable -Option Constant Executable ([String](Get-ExecutableName $ZipName $ExtractionDir))

    Set-Variable -Option Constant IsDirectory ([Bool]($ExtractionDir -and $Executable -like "$ExtractionDir\*"))
    Set-Variable -Option Constant TemporaryExe ([String]"$ExtractionPath\$Executable")
    Set-Variable -Option Constant TargetExe ([String]"$TargetPath\$Executable")

    # The name of a single program, such as Office Installer's, does not tell which version it is, so it is always
    # extracted again. A folder is kept: its name has the version, or it is Snappy Driver Installer's, where replacing it
    # would delete the drivers it has downloaded. So is anything in the app's own folder, which is new on every run and
    # so holds nothing older than the archive
    if (($Temp -or $IsDirectory) -and (Test-Path -LiteralPath $TargetExe)) {
        Write-LogWarning 'Previous extraction found, returning it'
        return $TargetExe
    }

    Write-ActivityProgress 70

    Initialize-AppDirectory

    Remove-File $TemporaryExe

    Remove-Directory $ExtractionPath

    New-Directory $ExtractionPath

    Write-ActivityProgress 75

    # Only a zip comes here: Start-DownloadUnzipAndRun extracts a download whose URL ends in '.zip'
    Expand-Archive -LiteralPath $ZipPath -DestinationPath $ExtractionPath -Force -ErrorAction Stop

    Write-ActivityProgress 80

    if (-not $IsDirectory) {
        if ($Temp) {
            Move-Item -LiteralPath $TemporaryExe -Destination $TargetExe -Force -ErrorAction Stop
        } else {
            Move-OutOfAppDirectory $TemporaryExe $TargetExe
        }
        Remove-Directory $ExtractionPath
    } elseif (-not $Temp) {
        Remove-Directory "$TargetPath\$ExtractionDir"
        Move-OutOfAppDirectory $ExtractionPath "$TargetPath\$ExtractionDir"
    }

    Out-Success
    Write-LogInfo "Files extracted to '$TargetPath'"

    return $TargetExe
}
