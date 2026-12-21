BeforeAll {
    # Untyped stubs so Pester can mock Windows-only commands on any host —
    # mocks and ParameterFilters bind against these simple parameters on every platform
    function powercfg { }

    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\..\Common\Open-InBrowser.ps1"
    . "$PSScriptRoot\..\Common\New-Directory.ps1"
    . "$PSScriptRoot\..\App lifecycle\Logger.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant PATH_REPORT_DIR ([String]'TEST_PATH_REPORT_DIR')

    Set-Variable -Option Constant TestReportPath ([String]"$PATH_REPORT_DIR\battery_report.html")
}

Describe 'Get-BatteryReport' {
    BeforeAll {
        Mock Write-LogInfo {}
        Mock New-Directory {}
        Mock powercfg {}
        Mock Open-InBrowser {}
        Mock Out-Success {}
        Mock Out-Failure {}
    }

    BeforeEach {
        $global:LASTEXITCODE = 0
    }

    It 'Should export and open battery report' {
        Get-BatteryReport

        Should -Invoke New-Directory -Exactly 1
        Should -Invoke New-Directory -Exactly 1 -ParameterFilter { $Path -eq $PATH_REPORT_DIR }
        Should -Invoke powercfg -Exactly 1
        Should -Invoke powercfg -Exactly 1 -ParameterFilter {
            $args[0] -eq '/BatteryReport' -and
            $args[1] -eq '/Output' -and
            $args[2] -eq $TestReportPath
        }
        Should -Invoke Open-InBrowser -Exactly 1
        Should -Invoke Open-InBrowser -Exactly 1 -ParameterFilter { $URL -eq $TestReportPath }
        Should -Invoke Out-Success -Exactly 1
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should fail when powercfg exits with an error' {
        Mock powercfg { $global:LASTEXITCODE = 1 }

        Get-BatteryReport

        Should -Invoke powercfg -Exactly 1
        Should -Invoke Open-InBrowser -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1 -ParameterFilter { $Message -like '*exited with code 1*' }
    }

    It 'Should handle New-Directory failure' {
        Mock New-Directory { throw $TestException }

        Get-BatteryReport

        Should -Invoke New-Directory -Exactly 1
        Should -Invoke powercfg -Exactly 0
        Should -Invoke Open-InBrowser -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }

    It 'Should handle powercfg failure' {
        Mock powercfg { throw $TestException }

        Get-BatteryReport

        Should -Invoke New-Directory -Exactly 1
        Should -Invoke powercfg -Exactly 1
        Should -Invoke Open-InBrowser -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }
}
