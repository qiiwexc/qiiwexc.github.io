function Get-ExecutableName {
    param(
        [Parameter(Position = 0, Mandatory)][String]$ZipName,
        [Parameter(Position = 1, Mandatory)][String]$ExtractionDir
    )

    switch -Wildcard ($ZipName) {
        'Office_Installer.zip' {
            return 'Office Installer.exe'
        }
        'cpu-z_*' {
            return "$ExtractionDir\cpuz_x64.exe"
        }
        'sdi.zip' {
            return "$ExtractionDir\SDI_auto.bat"
        }
        'ventoy*' {
            return "$ExtractionDir\$ExtractionDir\Ventoy2Disk.exe"
        }
        'Victoria*' {
            return "$ExtractionDir\$ExtractionDir\Victoria.exe"
        }
        Default {
            return ($ZipName -replace '\.[^.]+$', '') + '.exe'
        }
    }
}
