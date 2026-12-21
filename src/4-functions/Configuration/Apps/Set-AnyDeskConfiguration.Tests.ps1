BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\..\..\App lifecycle\Logger.ps1"
    . "$PSScriptRoot\..\Helpers\Write-ConfigurationFile.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant CONFIG_ANYDESK ([String]"TEST_KEY_1=NEW_1`nTEST_KEY_2=NEW_2`n")

    Set-Variable -Option Constant TestAppName ([String]'TEST_APP_NAME')
    Set-Variable -Option Constant TestExistingConfig ([String]"TEST_KEY_1=OLD_1`r`nTEST_KEY_3=KEPT_3")
    Set-Variable -Option Constant TestConfigPath ([String]"\\AppData\\Roaming\\$TestAppName\\user.conf$")
}

Describe 'Set-AnyDeskConfiguration' {
    BeforeAll {
        Mock Test-Path { return $False }
        Mock Get-Content { return $TestExistingConfig }
        Mock Write-ConfigurationFile {}
        Mock Out-Success {}
        Mock Out-Failure {}
    }

    It 'Should configure AnyDesk with no existing config' {
        Set-AnyDeskConfiguration $TestAppName

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Test-Path -Exactly 1 -ParameterFilter { $Path -match $TestConfigPath }
        Should -Invoke Get-Content -Exactly 0
        Should -Invoke Write-ConfigurationFile -Exactly 1
        Should -Invoke Write-ConfigurationFile -Exactly 1 -ParameterFilter {
            $AppName -eq $TestAppName -and
            $Content -eq $CONFIG_ANYDESK -and
            $Path -match $TestConfigPath
        }
        Should -Invoke Out-Success -Exactly 1
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should configure AnyDesk with existing config that ends in <Name>' -ForEach @(
        @{ Name = 'no line break'; Ending = '' }
        @{ Name = 'LF'; Ending = "`n" }
        @{ Name = 'CRLF'; Ending = "`r`n" }
    ) {
        Mock Test-Path { return $True }
        Mock Get-Content { return "$TestExistingConfig$Ending" }

        Set-AnyDeskConfiguration $TestAppName

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-Content -Exactly 1
        Should -Invoke Get-Content -Exactly 1 -ParameterFilter {
            $Path -match $TestConfigPath -and
            $Raw -eq $True -and
            $Encoding -eq 'UTF8'
        }
        Should -Invoke Write-ConfigurationFile -Exactly 1
        Should -Invoke Write-ConfigurationFile -Exactly 1 -ParameterFilter {
            $AppName -eq $TestAppName -and
            $Content -eq "TEST_KEY_3=KEPT_3`n$CONFIG_ANYDESK" -and
            $Path -match $TestConfigPath
        }
        Should -Invoke Out-Success -Exactly 1
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should configure AnyDesk when the existing config has nothing to keep' {
        Mock Test-Path { return $True }
        Mock Get-Content { return "TEST_KEY_1=OLD_1`r`n" }

        Set-AnyDeskConfiguration $TestAppName

        Should -Invoke Write-ConfigurationFile -Exactly 1
        Should -Invoke Write-ConfigurationFile -Exactly 1 -ParameterFilter { $Content -eq $CONFIG_ANYDESK }
        Should -Invoke Out-Success -Exactly 1
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should handle Test-Path failure' {
        Mock Test-Path { throw $TestException }

        Set-AnyDeskConfiguration $TestAppName

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-Content -Exactly 0
        Should -Invoke Write-ConfigurationFile -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }

    It 'Should handle Get-Content failure' {
        Mock Test-Path { return $True }
        Mock Get-Content { throw $TestException }

        Set-AnyDeskConfiguration $TestAppName

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-Content -Exactly 1
        Should -Invoke Write-ConfigurationFile -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }

    It 'Should handle Write-ConfigurationFile failure' {
        Mock Write-ConfigurationFile { throw $TestException }

        Set-AnyDeskConfiguration $TestAppName

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Get-Content -Exactly 0
        Should -Invoke Write-ConfigurationFile -Exactly 1
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }
}
