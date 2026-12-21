BeforeAll {
    # Untyped stubs so Pester can mock Windows-only commands on any host —
    # mocks and ParameterFilters bind against these simple parameters on every platform
    function DISM { }
    function sfc { }

    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\..\Common\types.ps1"
    . "$PSScriptRoot\..\App lifecycle\Initialize-AppDirectory.ps1"
    . "$PSScriptRoot\..\App lifecycle\Logger.ps1"
    . "$PSScriptRoot\..\App lifecycle\Progressbar.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant PATH_APP_DIR ([String]'TestDrive:\AppDir')
    Set-Variable -Option Constant PATH_SYSTEM_32 ([String]'TEST_PATH_SYSTEM_32')

    Set-Variable -Option Constant TestLogPath ([String]"$PATH_APP_DIR\windows_diagnostics.log")

    Set-Variable -Option Constant TestCbsLogPath ([String]"$env:SystemRoot\Logs\CBS\CBS.log")
}

Describe 'Start-WindowsDiagnostics' {
    BeforeAll {
        Mock New-Activity {}
        Mock Write-ActivityProgress {}
        Mock Write-ActivityCompleted {}
        Mock Initialize-AppDirectory {}
        Mock Out-Success {}
        Mock Out-Failure {}
        Mock Write-LogInfo {}
        Mock Start-Process {}
        Mock Set-Content {}
        Mock Test-Path { return $False }
        Mock Get-Content {}

        Mock DISM { return @('The operation completed successfully.') }
        Mock sfc { return @('Windows Resource Protection did not find any integrity violations.') }
    }

    BeforeEach {
        $global:LASTEXITCODE = 0
    }

    It 'Should run all diagnostics and open log' {
        Start-WindowsDiagnostics

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke DISM -Exactly 3
        Should -Invoke sfc -Exactly 1
        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Start-Process -Exactly 1 -ParameterFilter {
            $FilePath -eq "$PATH_SYSTEM_32\notepad.exe" -and
            $ArgumentList -eq $TestLogPath
        }
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should report a tool that exits with an error, and carry on with the rest' {
        Mock DISM { $global:LASTEXITCODE = 0x800f081f; return @('Error: 0x800f081f') } -ParameterFilter { $args -contains '/RestoreHealth' }
        Mock sfc { $global:LASTEXITCODE = 0; return @() }

        Start-WindowsDiagnostics

        Should -Invoke DISM -Exactly 3
        Should -Invoke sfc -Exactly 1
        Should -Invoke Out-Success -Exactly 3
        Should -Invoke Out-Failure -Exactly 1
        Should -Invoke Out-Failure -Exactly 1 -ParameterFilter { $Message -like 'DISM RestoreHealth failed: exit code *' }
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should update progress from the percentage a tool prints' {
        Mock DISM { return @('[==========                 20.0%                          ]') } -ParameterFilter { $args -contains '/ScanHealth' }

        Start-WindowsDiagnostics

        Should -Invoke Write-ActivityProgress -Exactly 1 -ParameterFilter { $PercentComplete -eq 19 }
    }

    # How sfc's output arrives through a pipe: UTF-16 read as single bytes, with a NUL after every character
    It 'Should update progress from the percentage sfc prints' {
        Mock sfc { return @(('Verification 50% complete.'.ToCharArray() | ForEach-Object { "$_`0" }) -join '') }

        Start-WindowsDiagnostics

        Should -Invoke Write-ActivityProgress -Exactly 1 -ParameterFilter { $PercentComplete -eq 75 }
    }

    It 'Should handle DISM CheckHealth failure' {
        Mock DISM { throw $TestException } -ParameterFilter { $args -contains '/CheckHealth' }

        Start-WindowsDiagnostics

        Should -Invoke Out-Failure -Exactly 1
        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should handle DISM ScanHealth failure' {
        Mock DISM { throw $TestException } -ParameterFilter { $args -contains '/ScanHealth' }

        Start-WindowsDiagnostics

        Should -Invoke Out-Failure -Exactly 1
        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should handle DISM RestoreHealth failure' {
        Mock DISM { throw $TestException } -ParameterFilter { $args -contains '/RestoreHealth' }

        Start-WindowsDiagnostics

        Should -Invoke Out-Failure -Exactly 1
        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should handle SFC failure' {
        Mock sfc { throw $TestException }

        Start-WindowsDiagnostics

        Should -Invoke Out-Failure -Exactly 1
        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should extract SR entries from CBS.log' {
        Mock Test-Path { return $True }
        Mock Get-Content {
            return @(
                'Some unrelated log line',
                '[SR] Beginning Verify and Repair transaction',
                '[SR] Cannot repair member file',
                'Another unrelated line',
                '[SR] Verify complete'
            )
        }

        Start-WindowsDiagnostics

        Should -Invoke Get-Content -Exactly 1
        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should report no SFC entries when CBS.log has none' {
        Mock Test-Path { return $True }
        Mock Get-Content {
            return @(
                'Some unrelated log line',
                'Another unrelated line'
            )
        }

        Start-WindowsDiagnostics

        Should -Invoke Get-Content -Exactly 1
        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should handle CBS.log read failure' {
        Mock Test-Path { return $True }
        Mock Get-Content { throw $TestException }

        Start-WindowsDiagnostics

        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }
}
