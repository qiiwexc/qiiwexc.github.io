BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\..\Configuration\Windows\Tools\Assertions.ps1"
    . "$PSScriptRoot\..\App lifecycle\Logger.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant TestClassName ([string]'MDM_EnterpriseModernAppManagement_AppManagement01')
    Set-Variable -Option Constant TestNamespace ([string]'root\cimv2\mdm\dmmap')
    Set-Variable -Option Constant TestAppManagement ([CimInstance]::new($TestClassName, $TestNamespace))
}

Describe 'Update-MicrosoftStoreApps' {
    BeforeAll {
        Mock Write-LogInfo {}
        Mock Write-LogWarning {}
        Mock Test-WindowsDebloatIsRunning {}
        Mock Get-CimInstance { return $TestAppManagement }
        Mock Invoke-CimMethod { return [PSCustomObject]@{ ReturnValue = 0 } }
        Mock Out-Success {}
        Mock Out-Failure {}
    }

    It 'Should update Microsoft Store apps' {
        Update-MicrosoftStoreApps

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Get-CimInstance -Exactly 1
        Should -Invoke Get-CimInstance -Exactly 1 -ParameterFilter {
            $ClassName -eq $TestClassName -and
            $Namespace -eq $TestNamespace
        }
        Should -Invoke Invoke-CimMethod -Exactly 1
        Should -Invoke Invoke-CimMethod -Exactly 1 -ParameterFilter {
            $InputObject -eq $TestAppManagement -and
            $MethodName -eq 'UpdateScanMethod'
        }
        Should -Invoke Out-Success -Exactly 1
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should exit if Windows debloat is running' {
        Mock Test-WindowsDebloatIsRunning { return @(@{ ProcessName = 'powershell' }) }

        Update-MicrosoftStoreApps

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 2
        Should -Invoke Get-CimInstance -Exactly 0
        Should -Invoke Invoke-CimMethod -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should handle Test-WindowsDebloatIsRunning failure' {
        Mock Test-WindowsDebloatIsRunning { throw $TestException }

        Update-MicrosoftStoreApps

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Get-CimInstance -Exactly 0
        Should -Invoke Invoke-CimMethod -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }

    # Neither command fails on its own then: it writes an error and goes on
    It 'Should make every step stop at an error' {
        Update-MicrosoftStoreApps

        Should -Invoke Get-CimInstance -Exactly 1 -ParameterFilter { $ErrorAction -eq 'Stop' }
        Should -Invoke Invoke-CimMethod -Exactly 1 -ParameterFilter { $ErrorAction -eq 'Stop' }
    }

    It 'Should not report success when Windows has nothing to start the update with' {
        Mock Get-CimInstance {}

        Update-MicrosoftStoreApps

        Should -Invoke Invoke-CimMethod -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }

    It 'Should not report success when Windows refuses to start the update' {
        Mock Invoke-CimMethod { return [PSCustomObject]@{ ReturnValue = 1 } }

        Update-MicrosoftStoreApps

        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1 -ParameterFilter { $Message -like '*code 1*' }
    }

    It 'Should handle Get-CimInstance failure' {
        Mock Get-CimInstance { throw $TestException }

        Update-MicrosoftStoreApps

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Get-CimInstance -Exactly 1
        Should -Invoke Invoke-CimMethod -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }

    It 'Should handle Invoke-CimMethod failure' {
        Mock Invoke-CimMethod { throw $TestException }

        Update-MicrosoftStoreApps

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Get-CimInstance -Exactly 1
        Should -Invoke Invoke-CimMethod -Exactly 1
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }
}
