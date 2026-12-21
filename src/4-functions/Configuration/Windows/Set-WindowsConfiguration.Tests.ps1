#pester:no-parallel - builds WPF controls, which need an STA thread, and parallel workers are MTA

BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\..\..\App lifecycle\Logger.ps1"
    . "$PSScriptRoot\..\..\App lifecycle\Progressbar.ps1"
    . "$PSScriptRoot\Tools\Assertions.ps1"
    . "$PSScriptRoot\New-RestorePoint.ps1"
    . "$PSScriptRoot\Remove-Annoyances.ps1"
    . "$PSScriptRoot\Set-MalwareProtectionConfiguration.ps1"
    . "$PSScriptRoot\Set-PowerSchemeConfiguration.ps1"
    . "$PSScriptRoot\Set-BaselineConfiguration.ps1"
    . "$PSScriptRoot\Set-LocalizationConfiguration.ps1"
    . "$PSScriptRoot\Set-PerformanceConfiguration.ps1"
    . "$PSScriptRoot\Set-PersonalizationConfiguration.ps1"
    . "$PSScriptRoot\Set-PrivacyConfiguration.ps1"
    . "$PSScriptRoot\Set-SecurityConfiguration.ps1"
    . "$PSScriptRoot\Set-StrictSecurityConfiguration.ps1"

    Add-Type -AssemblyName PresentationFramework
    Add-Type -AssemblyName PresentationCore

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    function New-TestCheckBox([Bool]$IsChecked) {
        $cb = New-Object Windows.Controls.CheckBox
        $cb.IsChecked = $IsChecked
        return $cb
    }

    Set-Variable -Option Constant TestCheckboxSecurityChecked (New-TestCheckBox -IsChecked $True)
    Set-Variable -Option Constant TestCheckboxPerformanceChecked (New-TestCheckBox -IsChecked $True)
    Set-Variable -Option Constant TestCheckboxBaselineChecked (New-TestCheckBox -IsChecked $True)
    Set-Variable -Option Constant TestCheckboxAnnoyancesChecked (New-TestCheckBox -IsChecked $True)
    Set-Variable -Option Constant TestCheckboxPrivacyChecked (New-TestCheckBox -IsChecked $True)
    Set-Variable -Option Constant TestCheckboxLocalizationChecked (New-TestCheckBox -IsChecked $True)
    Set-Variable -Option Constant TestCheckboxPersonalizationChecked (New-TestCheckBox -IsChecked $True)
    Set-Variable -Option Constant TestCheckboxStrictSecurityChecked (New-TestCheckBox -IsChecked $True)

    Set-Variable -Option Constant TestCheckboxSecurityUnchecked (New-TestCheckBox -IsChecked $False)
    Set-Variable -Option Constant TestCheckboxPerformanceUnchecked (New-TestCheckBox -IsChecked $False)
    Set-Variable -Option Constant TestCheckboxBaselineUnchecked (New-TestCheckBox -IsChecked $False)
    Set-Variable -Option Constant TestCheckboxAnnoyancesUnchecked (New-TestCheckBox -IsChecked $False)
    Set-Variable -Option Constant TestCheckboxPrivacyUnchecked (New-TestCheckBox -IsChecked $False)
    Set-Variable -Option Constant TestCheckboxLocalizationUnchecked (New-TestCheckBox -IsChecked $False)
    Set-Variable -Option Constant TestCheckboxPersonalizationUnchecked (New-TestCheckBox -IsChecked $False)
    Set-Variable -Option Constant TestCheckboxStrictSecurityUnchecked (New-TestCheckBox -IsChecked $False)
}

Describe 'Set-WindowsConfiguration' {
    BeforeAll {
        Mock Test-WindowsDebloatIsRunning {}
        Mock Test-OOShutUp10IsRunning {}
        Mock Write-LogWarning {}
        Mock New-Activity {}
        Mock Write-ActivityProgress {}
        Mock Remove-Annoyances {}
        Mock Set-MalwareProtectionConfiguration {}
        Mock Set-PowerSchemeConfiguration {}
        Mock Set-BaselineConfiguration {}
        Mock Set-LocalizationConfiguration {}
        Mock Set-PerformanceConfiguration {}
        Mock Set-PersonalizationConfiguration {}
        Mock Set-PrivacyConfiguration {}
        Mock Set-SecurityConfiguration {}
        Mock Set-StrictSecurityConfiguration {}
        Mock Write-ActivityCompleted {}
        Mock New-RestorePoint {}
        Mock Out-Failure {}
    }

    It 'Should create a restore point, then apply checked configurations' {
        Set-WindowsConfiguration $TestCheckboxSecurityChecked `
            $TestCheckboxPerformanceChecked `
            $TestCheckboxBaselineChecked `
            $TestCheckboxAnnoyancesChecked `
            $TestCheckboxPrivacyChecked `
            $TestCheckboxLocalizationChecked `
            $TestCheckboxPersonalizationChecked `
            $TestCheckboxStrictSecurityChecked `
            -RestorePoint

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-RestorePoint -Exactly 1
        Should -Invoke Out-Failure -Exactly 0
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 1
        Should -Invoke Set-SecurityConfiguration -Exactly 1
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 1
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 1
        Should -Invoke Set-PerformanceConfiguration -Exactly 1
        Should -Invoke Set-BaselineConfiguration -Exactly 1
        Should -Invoke Remove-Annoyances -Exactly 1
        Should -Invoke Set-PrivacyConfiguration -Exactly 1
        Should -Invoke Set-LocalizationConfiguration -Exactly 1
        Should -Invoke Set-PersonalizationConfiguration -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should say that nothing can be undone without a restore point' {
        Set-WindowsConfiguration $TestCheckboxSecurityChecked `
            $TestCheckboxPerformanceUnchecked `
            $TestCheckboxBaselineUnchecked `
            $TestCheckboxAnnoyancesUnchecked `
            $TestCheckboxPrivacyUnchecked `
            $TestCheckboxLocalizationUnchecked `
            $TestCheckboxPersonalizationUnchecked `
            $TestCheckboxStrictSecurityUnchecked

        Should -Invoke New-RestorePoint -Exactly 0
        Should -Invoke Write-LogWarning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 1 -ParameterFilter { $Message -match 'undone by hand' }
        Should -Invoke Set-SecurityConfiguration -Exactly 1
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should apply the strict security configuration on its own' {
        Set-WindowsConfiguration $TestCheckboxSecurityUnchecked `
            $TestCheckboxPerformanceUnchecked `
            $TestCheckboxBaselineUnchecked `
            $TestCheckboxAnnoyancesUnchecked `
            $TestCheckboxPrivacyUnchecked `
            $TestCheckboxLocalizationUnchecked `
            $TestCheckboxPersonalizationUnchecked `
            $TestCheckboxStrictSecurityChecked `
            -RestorePoint

        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should change nothing when the restore point cannot be created' {
        Mock New-RestorePoint { throw $TestException }

        Set-WindowsConfiguration $TestCheckboxSecurityChecked `
            $TestCheckboxPerformanceChecked `
            $TestCheckboxBaselineChecked `
            $TestCheckboxAnnoyancesChecked `
            $TestCheckboxPrivacyChecked `
            $TestCheckboxLocalizationChecked `
            $TestCheckboxPersonalizationChecked `
            $TestCheckboxStrictSecurityChecked `
            -RestorePoint

        Should -Invoke New-RestorePoint -Exactly 1
        Should -Invoke Out-Failure -Exactly 1 -ParameterFilter { $Message -match "nothing was changed.*$TestException" }
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 0
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 0
        Should -Invoke Set-LocalizationConfiguration -Exactly 0
        Should -Invoke Set-PersonalizationConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 1 -ParameterFilter { $Success -eq $False }
    }

    It 'Should not apply unchecked configurations' {
        Set-WindowsConfiguration $TestCheckboxSecurityUnchecked `
            $TestCheckboxPerformanceUnchecked `
            $TestCheckboxBaselineUnchecked `
            $TestCheckboxAnnoyancesUnchecked `
            $TestCheckboxPrivacyUnchecked `
            $TestCheckboxLocalizationUnchecked `
            $TestCheckboxPersonalizationUnchecked `
            $TestCheckboxStrictSecurityUnchecked `
            -RestorePoint

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke New-Activity -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 0
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 0
        Should -Invoke Set-LocalizationConfiguration -Exactly 0
        Should -Invoke Set-PersonalizationConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should exit if Windows debloat is running' {
        Mock Test-WindowsDebloatIsRunning { return @(@{ ProcessName = 'powershell' }) }

        Set-WindowsConfiguration $TestCheckboxSecurityChecked `
            $TestCheckboxPerformanceChecked `
            $TestCheckboxBaselineChecked `
            $TestCheckboxAnnoyancesChecked `
            $TestCheckboxPrivacyChecked `
            $TestCheckboxLocalizationChecked `
            $TestCheckboxPersonalizationChecked `
            $TestCheckboxStrictSecurityChecked

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 0
        Should -Invoke Write-LogWarning -Exactly 2
        Should -Invoke New-Activity -Exactly 0
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 0
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 0
        Should -Invoke Set-LocalizationConfiguration -Exactly 0
        Should -Invoke Set-PersonalizationConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should exit if OOShutUp10 is running' {
        Mock Test-OOShutUp10IsRunning { return @(@{ ProcessName = 'OOSU10' }) }

        Set-WindowsConfiguration $TestCheckboxSecurityChecked `
            $TestCheckboxPerformanceChecked `
            $TestCheckboxBaselineChecked `
            $TestCheckboxAnnoyancesChecked `
            $TestCheckboxPrivacyChecked `
            $TestCheckboxLocalizationChecked `
            $TestCheckboxPersonalizationChecked `
            $TestCheckboxStrictSecurityChecked

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 2
        Should -Invoke New-Activity -Exactly 0
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 0
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 0
        Should -Invoke Set-LocalizationConfiguration -Exactly 0
        Should -Invoke Set-PersonalizationConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Test-WindowsDebloatIsRunning failure' {
        Mock Test-WindowsDebloatIsRunning { throw $TestException }

        { Set-WindowsConfiguration $TestCheckboxSecurityChecked `
                $TestCheckboxPerformanceUnchecked `
                $TestCheckboxBaselineUnchecked `
                $TestCheckboxAnnoyancesUnchecked `
                $TestCheckboxPrivacyUnchecked `
                $TestCheckboxLocalizationUnchecked `
                $TestCheckboxPersonalizationUnchecked `
                $TestCheckboxStrictSecurityUnchecked `
                -RestorePoint
        } | Should -Throw $TestException

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 0
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke New-Activity -Exactly 0
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 0
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 0
        Should -Invoke Set-LocalizationConfiguration -Exactly 0
        Should -Invoke Set-PersonalizationConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Test-OOShutUp10IsRunning failure' {
        Mock Test-OOShutUp10IsRunning { throw $TestException }

        { Set-WindowsConfiguration $TestCheckboxSecurityChecked `
                $TestCheckboxPerformanceUnchecked `
                $TestCheckboxBaselineUnchecked `
                $TestCheckboxAnnoyancesUnchecked `
                $TestCheckboxPrivacyUnchecked `
                $TestCheckboxLocalizationUnchecked `
                $TestCheckboxPersonalizationUnchecked `
                $TestCheckboxStrictSecurityUnchecked `
                -RestorePoint
        } | Should -Throw $TestException

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke New-Activity -Exactly 0
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 0
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 0
        Should -Invoke Set-LocalizationConfiguration -Exactly 0
        Should -Invoke Set-PersonalizationConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Set-BaselineConfiguration failure' {
        Mock Set-BaselineConfiguration { throw $TestException }

        { Set-WindowsConfiguration $TestCheckboxSecurityUnchecked `
                $TestCheckboxPerformanceUnchecked `
                $TestCheckboxBaselineChecked `
                $TestCheckboxAnnoyancesUnchecked `
                $TestCheckboxPrivacyUnchecked `
                $TestCheckboxLocalizationUnchecked `
                $TestCheckboxPersonalizationUnchecked `
                $TestCheckboxStrictSecurityUnchecked `
                -RestorePoint
        } | Should -Throw $TestException

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke New-Activity -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 1
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 0
        Should -Invoke Set-LocalizationConfiguration -Exactly 0
        Should -Invoke Set-PersonalizationConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Set-PrivacyConfiguration failure' {
        Mock Set-PrivacyConfiguration { throw $TestException }

        { Set-WindowsConfiguration $TestCheckboxSecurityUnchecked `
                $TestCheckboxPerformanceUnchecked `
                $TestCheckboxBaselineUnchecked `
                $TestCheckboxAnnoyancesUnchecked `
                $TestCheckboxPrivacyChecked `
                $TestCheckboxLocalizationUnchecked `
                $TestCheckboxPersonalizationUnchecked `
                $TestCheckboxStrictSecurityUnchecked `
                -RestorePoint
        } | Should -Throw $TestException

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke New-Activity -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 0
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 1
        Should -Invoke Set-LocalizationConfiguration -Exactly 0
        Should -Invoke Set-PersonalizationConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Set-LocalizationConfiguration failure' {
        Mock Set-LocalizationConfiguration { throw $TestException }

        { Set-WindowsConfiguration $TestCheckboxSecurityUnchecked `
                $TestCheckboxPerformanceUnchecked `
                $TestCheckboxBaselineUnchecked `
                $TestCheckboxAnnoyancesUnchecked `
                $TestCheckboxPrivacyUnchecked `
                $TestCheckboxLocalizationChecked `
                $TestCheckboxPersonalizationUnchecked `
                $TestCheckboxStrictSecurityUnchecked `
                -RestorePoint
        } | Should -Throw $TestException

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke New-Activity -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 0
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 0
        Should -Invoke Set-LocalizationConfiguration -Exactly 1
        Should -Invoke Set-PersonalizationConfiguration -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Set-PersonalizationConfiguration failure' {
        Mock Set-PersonalizationConfiguration { throw $TestException }

        { Set-WindowsConfiguration $TestCheckboxSecurityUnchecked `
                $TestCheckboxPerformanceUnchecked `
                $TestCheckboxBaselineUnchecked `
                $TestCheckboxAnnoyancesUnchecked `
                $TestCheckboxPrivacyUnchecked `
                $TestCheckboxLocalizationUnchecked `
                $TestCheckboxPersonalizationChecked `
                $TestCheckboxStrictSecurityUnchecked `
                -RestorePoint
        } | Should -Throw $TestException

        Should -Invoke Test-WindowsDebloatIsRunning -Exactly 1
        Should -Invoke Test-OOShutUp10IsRunning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke New-Activity -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-SecurityConfiguration -Exactly 0
        Should -Invoke Set-StrictSecurityConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-PerformanceConfiguration -Exactly 0
        Should -Invoke Set-BaselineConfiguration -Exactly 0
        Should -Invoke Remove-Annoyances -Exactly 0
        Should -Invoke Set-PrivacyConfiguration -Exactly 0
        Should -Invoke Set-LocalizationConfiguration -Exactly 0
        Should -Invoke Set-PersonalizationConfiguration -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }
}
