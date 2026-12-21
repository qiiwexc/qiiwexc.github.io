BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\Get-ExecutableName.ps1"
    . "$PSScriptRoot\Move-OutOfAppDirectory.ps1"
    . "$PSScriptRoot\New-Directory.ps1"
    . "$PSScriptRoot\Remove-Directory.ps1"
    . "$PSScriptRoot\Remove-File.ps1"
    . "$PSScriptRoot\..\App lifecycle\Initialize-AppDirectory.ps1"
    . "$PSScriptRoot\..\App lifecycle\Logger.ps1"
    . "$PSScriptRoot\..\App lifecycle\Progressbar.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant PATH_APP_DIR ([String]'TEST_PATH_APP_DIR')
    Set-Variable -Option Constant PATH_WORKING_DIR ([String]'TEST_PATH_WORKING_DIR')

    Set-Variable -Option Constant TestArchiveFileName ([String]'TEST_ARCHIVE_FILE_NAME')
    Set-Variable -Option Constant TestExeFileName ([String]'TEST_EXE_FILE_NAME')

    Set-Variable -Option Constant TestArchiveBasePath ([String]'TEST_ARCHIVE_BASE_PATH')

    Set-Variable -Option Constant TestExtractionPath ([String]"$TestArchiveBasePath\$TestArchiveFileName")
    Set-Variable -Option Constant TestZipFilePath ([String]"$TestExtractionPath.zip")
    Set-Variable -Option Constant TestExeFilePath ([String]"$TestExtractionPath.exe")

    Set-Variable -Option Constant TestExtractionExe ([String]"$TestExtractionPath\$TestExeFilePath")
    Set-Variable -Option Constant TestTemporaryExe ([String]"$TestExtractionPath\$TestExeFileName")
}

Describe 'Expand-Zip' {
    BeforeAll {
        Mock Test-Path { return $True } -ParameterFilter { $LiteralPath -eq $TestZipFilePath }
        Mock Write-ActivityProgress {}
        Mock Write-LogWarning {}
        Mock Get-ExecutableName { return $TestExeFileName }
        Mock Test-Path { return $False }
        Mock Initialize-AppDirectory {}
        Mock Remove-File {}
        Mock Remove-Directory {}
        Mock New-Directory {}
        Mock Expand-Archive {}
        Mock Move-Item {}
        Mock Move-OutOfAppDirectory {}
        Mock Out-Success {}
        Mock Write-LogInfo {}
    }

    It 'Should throw when archive does not exist' {
        Mock Test-Path { return $False } -ParameterFilter { $LiteralPath -eq $TestZipFilePath }

        { Expand-Zip $TestZipFilePath } | Should -Throw 'Archive not found*'

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 0
        Should -Invoke Initialize-AppDirectory -Exactly 0
        Should -Invoke Remove-File -Exactly 0
        Should -Invoke Remove-Directory -Exactly 0
        Should -Invoke New-Directory -Exactly 0
        Should -Invoke Expand-Archive -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should extract zip file to default path' {
        Set-Variable -Option Constant TestTargetExe ([String]"$PATH_WORKING_DIR\$TestExeFileName")

        Expand-Zip $TestZipFilePath | Should -BeExactly $TestTargetExe

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 1 -ParameterFilter {
            $ZipName -eq "$TestArchiveFileName.zip" -and
            $ExtractionDir -eq $TestArchiveFileName
        }
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Remove-File -Exactly 1
        Should -Invoke Remove-File -Exactly 1 -ParameterFilter { $FilePath -eq $TestTemporaryExe }
        Should -Invoke Remove-Directory -Exactly 2
        Should -Invoke Remove-Directory -Exactly 2 -ParameterFilter { $DirectoryPath -eq $TestExtractionPath }
        Should -Invoke New-Directory -Exactly 1
        Should -Invoke New-Directory -Exactly 1 -ParameterFilter { $Path -eq $TestExtractionPath }
        Should -Invoke Expand-Archive -Exactly 1
        Should -Invoke Expand-Archive -Exactly 1
        Should -Invoke Expand-Archive -Exactly 1 -ParameterFilter {
            $LiteralPath -eq $TestZipFilePath -and
            $DestinationPath -eq $TestExtractionPath -and
            $Force -eq $True
        }
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 1 -ParameterFilter {
            $Path -eq $TestTemporaryExe -and
            $Destination -eq $TestTargetExe
        }
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should extract zip file to temporary path' {
        Set-Variable -Option Constant TestTargetExe ([String]"$PATH_APP_DIR\$TestExeFileName")

        Expand-Zip $TestZipFilePath -Temp | Should -BeExactly $TestTargetExe

        Should -Invoke Test-Path -Exactly 2
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Remove-File -Exactly 1
        Should -Invoke Remove-Directory -Exactly 2
        Should -Invoke New-Directory -Exactly 1
        Should -Invoke Expand-Archive -Exactly 1
        Should -Invoke Expand-Archive -Exactly 1 -ParameterFilter {
            $LiteralPath -eq $TestZipFilePath -and
            $DestinationPath -eq $TestExtractionPath -and
            $Force -eq $True
        }
        # Within the app's own folder, so there are no permissions to leave behind
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Move-Item -Exactly 1
        Should -Invoke Move-Item -Exactly 1 -ParameterFilter {
            $LiteralPath -eq $TestTemporaryExe -and
            $Destination -eq $TestTargetExe -and
            $Force -eq $True
        }
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should extract zip file with directory structure' {
        Set-Variable -Option Constant TestNestedExtractionExe ([String]"$TestExtractionPath\$TestArchiveFileName\$TestExeFileName")
        Set-Variable -Option Constant TestTargetExe ([String]"$PATH_WORKING_DIR\$TestArchiveFileName\$TestExeFileName")

        Mock Get-ExecutableName { return "$TestArchiveFileName\$TestExeFileName" }

        Expand-Zip $TestZipFilePath | Should -BeExactly $TestTargetExe

        Should -Invoke Test-Path -Exactly 2
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Remove-File -Exactly 1
        Should -Invoke Remove-File -Exactly 1 -ParameterFilter { $FilePath -eq $TestNestedExtractionExe }
        Should -Invoke Remove-Directory -Exactly 2
        Should -Invoke Remove-Directory -Exactly 1 -ParameterFilter { $DirectoryPath -eq $TestExtractionPath }
        Should -Invoke New-Directory -Exactly 1
        Should -Invoke New-Directory -Exactly 1 -ParameterFilter { $Path -eq $TestExtractionPath }
        Should -Invoke Expand-Archive -Exactly 1
        Should -Invoke Expand-Archive -Exactly 1 -ParameterFilter {
            $LiteralPath -eq $TestZipFilePath -and
            $DestinationPath -eq $TestExtractionPath -and
            $Force -eq $True
        }
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 1 -ParameterFilter {
            $Path -eq $TestExtractionPath -and
            $Destination -eq "$PATH_WORKING_DIR\$TestArchiveFileName"
        }
        Should -Invoke Out-Success -Exactly 1
    }

    # Its name does not tell its version, so what is there may be an older one
    It 'Should replace a single program extracted earlier' {
        Mock Test-Path { return $True }

        Expand-Zip $TestZipFilePath | Should -BeExactly "$PATH_WORKING_DIR\$TestExeFileName"

        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Expand-Archive -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 1 -ParameterFilter { $Destination -eq "$PATH_WORKING_DIR\$TestExeFileName" }
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should return <Case> extracted earlier' -ForEach @(
        @{ Case = 'a folder'; Executable = 'TEST_ARCHIVE_FILE_NAME\TEST_EXE_FILE_NAME'; Temp = $False; Folder = 'TEST_PATH_WORKING_DIR' }
        @{ Case = 'a program of this run'; Executable = 'TEST_EXE_FILE_NAME'; Temp = $True; Folder = 'TEST_PATH_APP_DIR' }
    ) {
        Mock Get-ExecutableName { return $Executable }
        Mock Test-Path { return $True }

        Expand-Zip $TestZipFilePath -Temp:$Temp | Should -BeExactly "$Folder\$Executable"

        Should -Invoke Test-Path -Exactly 2
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 0
        Should -Invoke Remove-File -Exactly 0
        Should -Invoke Remove-Directory -Exactly 0
        Should -Invoke New-Directory -Exactly 0
        Should -Invoke Expand-Archive -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Test-Path failure' {
        Mock Test-Path { throw $TestException } -ParameterFilter { $LiteralPath -eq $TestZipFilePath }

        { Expand-Zip $TestZipFilePath } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 0
        Should -Invoke Initialize-AppDirectory -Exactly 0
        Should -Invoke Remove-File -Exactly 0
        Should -Invoke Remove-Directory -Exactly 0
        Should -Invoke New-Directory -Exactly 0
        Should -Invoke Expand-Archive -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Initialize-AppDirectory failure' {
        Mock Initialize-AppDirectory { throw $TestException }

        { Expand-Zip $TestZipFilePath } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Remove-File -Exactly 0
        Should -Invoke Remove-Directory -Exactly 0
        Should -Invoke New-Directory -Exactly 0
        Should -Invoke Expand-Archive -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Remove-File failure' {
        Mock Remove-File { throw $TestException }

        { Expand-Zip $TestZipFilePath } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Remove-File -Exactly 1
        Should -Invoke Remove-Directory -Exactly 0
        Should -Invoke New-Directory -Exactly 0
        Should -Invoke Expand-Archive -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Remove-Directory failure' {
        Mock Remove-Directory { throw $TestException }

        { Expand-Zip $TestZipFilePath } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Remove-File -Exactly 1
        Should -Invoke Remove-Directory -Exactly 1
        Should -Invoke New-Directory -Exactly 0
        Should -Invoke Expand-Archive -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle New-Directory failure' {
        Mock New-Directory { throw $TestException }

        { Expand-Zip $TestZipFilePath } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Remove-File -Exactly 1
        Should -Invoke Remove-Directory -Exactly 1
        Should -Invoke New-Directory -Exactly 1
        Should -Invoke Expand-Archive -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Expand-Archive failure' {
        Mock Expand-Archive { throw $TestException }

        { Expand-Zip $TestZipFilePath } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Remove-File -Exactly 1
        Should -Invoke Remove-Directory -Exactly 1
        Should -Invoke New-Directory -Exactly 1
        Should -Invoke Expand-Archive -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Move-OutOfAppDirectory failure' {
        Mock Move-OutOfAppDirectory { throw $TestException }

        { Expand-Zip $TestZipFilePath } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-ExecutableName -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Remove-File -Exactly 1
        Should -Invoke Remove-Directory -Exactly 1
        Should -Invoke New-Directory -Exactly 1
        Should -Invoke Expand-Archive -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Out-Success -Exactly 0
    }
}
