BeforeAll {
    # Untyped stubs so Pester can mock Windows-only commands on any host вЂ”
    # mocks and ParameterFilters bind against these simple parameters on every platform
    function Get-CimInstance { [CmdletBinding()] param([String]$ClassName, [String[]]$Property) }

    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\..\Common\Remove-Directory.ps1"
    . "$PSScriptRoot\Initialize-AppDirectory.ps1"
    . "$PSScriptRoot\Logger.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant PATH_APP_DIR ([String]"$TestDrive\qiiwexc_100_aaaaaaaaaaaa")

    function New-TestProcess {
        param(
            [Parameter(Position = 0, Mandatory)][Int]$ProcessId,
            [String]$ExecutablePath,
            [String]$CommandLine
        )

        return [PSCustomObject]@{ ProcessId = $ProcessId; ExecutablePath = $ExecutablePath; CommandLine = $CommandLine }
    }
}

Describe 'Remove-OldAppDirectory' {
    BeforeAll {
        Mock Get-CimInstance { return @((New-TestProcess 4), (New-TestProcess 100 -CommandLine 'powershell.exe')) }
        Mock Test-AdministratorOwned { return $True }
        Mock Write-LogDebug {}
    }

    BeforeEach {
        foreach ($Name in @('qiiwexc_100_aaaaaaaaaaaa', 'qiiwexc_200_bbbbbbbbbbbb', 'qiiwexc_300_cccccccccccc')) {
            $Null = New-Item -ItemType File -Force "$TestDrive\$Name\TEST_DOWNLOAD"
        }
    }

    It 'Should remove the folders of earlier runs, and keep its own' {
        Remove-OldAppDirectory

        $PATH_APP_DIR | Should -Exist
        "$TestDrive\qiiwexc_200_bbbbbbbbbbbb" | Should -Not -Exist
        "$TestDrive\qiiwexc_300_cccccccccccc" | Should -Not -Exist
        Should -Invoke Get-CimInstance -Exactly 1 -ParameterFilter { $ClassName -eq 'Win32_Process' }
        Should -Invoke Write-LogDebug -Exactly 0
    }

    It 'Should keep a folder <Reason>' -ForEach @(
        @{ Reason = 'whose copy of the app is still running'; ProcessId = 200; ExecutablePath = ''; CommandLine = '' }
        @{ Reason = 'that a program runs from'; ProcessId = 5; ExecutablePath = 'C:\ProgramData\qiiwexc_200_bbbbbbbbbbbb\OOSU10.exe'; CommandLine = '' }
        @{ Reason = 'that a script runs from'; ProcessId = 5; ExecutablePath = ''; CommandLine = 'powershell.exe -File "C:\ProgramData\qiiwexc_200_bbbbbbbbbbbb\Win11Debloat.ps1"' }
    ) {
        Mock Get-CimInstance { return New-TestProcess $ProcessId -ExecutablePath $ExecutablePath -CommandLine $CommandLine }

        Remove-OldAppDirectory

        "$TestDrive\qiiwexc_200_bbbbbbbbbbbb\TEST_DOWNLOAD" | Should -Exist
        "$TestDrive\qiiwexc_300_cccccccccccc" | Should -Not -Exist
    }

    It 'Should keep a folder that another program has created' {
        Mock Test-AdministratorOwned { return $Path -notlike '*qiiwexc_200_*' }

        Remove-OldAppDirectory

        "$TestDrive\qiiwexc_200_bbbbbbbbbbbb\TEST_DOWNLOAD" | Should -Exist
        "$TestDrive\qiiwexc_300_cccccccccccc" | Should -Not -Exist
    }

    It 'Should keep a folder that is not named like one of the app' {
        $Null = New-Item -ItemType Directory "$TestDrive\qiiwexc_backup"

        Remove-OldAppDirectory

        "$TestDrive\qiiwexc_backup" | Should -Exist
    }

    It 'Should not list the processes when there is nothing to remove' {
        Remove-Item -Recurse -Force "$TestDrive\qiiwexc_200_bbbbbbbbbbbb", "$TestDrive\qiiwexc_300_cccccccccccc"

        Remove-OldAppDirectory

        Should -Invoke Get-CimInstance -Exactly 0
        Should -Invoke Write-LogDebug -Exactly 0
    }

    It 'Should remove nothing when the processes cannot be listed' {
        Mock Get-CimInstance { throw $TestException }

        Remove-OldAppDirectory

        "$TestDrive\qiiwexc_200_bbbbbbbbbbbb\TEST_DOWNLOAD" | Should -Exist
        Should -Invoke Write-LogDebug -Exactly 1 -ParameterFilter { $Message -match $TestException }
    }
}
