# The whole window, opened through the entry point: what the tests of the tabs and the components leave out are its XAML,
# its handlers and the entry point itself, where a mistake would otherwise show at the app's first start
Describe 'Window' -Skip:([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
    BeforeAll {
        Set-Variable -Option Constant TestFolder ([String](Get-Item 'TestDrive:\').FullName)
        Set-Variable -Option Constant ReportPath ([String]"$TestFolder\report.json")
        Set-Variable -Option Constant ErrorPath ([String]"$TestFolder\errors.txt")
        Set-Variable -Option Constant SourcePath ([String]"$(Split-Path -Parent (Split-Path -Parent $PSScriptRoot))\src")

        # In a process of its own, as the app's constants and types cannot be defined twice, and hidden with its console
        [String[]]$Arguments = @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$PSScriptRoot\Invoke-WindowSmokeTest.ps1`"",
            '-SourcePath', "`"$SourcePath`"", '-ReportPath', "`"$ReportPath`""
        )
        $Process = Start-Process "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" $Arguments -PassThru -WindowStyle Hidden -RedirectStandardOutput "$TestFolder\output.txt" -RedirectStandardError $ErrorPath

        # It takes a few seconds. A window that never closes would keep the test run waiting for good
        if (-not $Process.WaitForExit(120000)) {
            $Process.Kill()
            throw 'The window did not close within two minutes'
        }
        if (-not (Test-Path -LiteralPath $ReportPath)) {
            throw "The window could not be opened: $([IO.File]::ReadAllText($ErrorPath))"
        }

        Set-Variable -Option Constant Report ([PSCustomObject]([IO.File]::ReadAllText($ReportPath) | ConvertFrom-Json))
    }

    It 'Should open, and end the app once closed' {
        $Report.UnexpectedFailure | Should -BeNullOrEmpty
        $Report.UnexpectedMessage | Should -BeNullOrEmpty
        $Report.ClosedByItself | Should -BeTrue
        $Report.ReachedEndOfProgram | Should -BeTrue
    }

    It 'Should show every tab with its cards' {
        @($Report.Tabs | ForEach-Object { $_.Name }) | Should -BeExactly @('Home', 'Installs', 'Configuration', 'Diagnostics and recovery')
        foreach ($Tab in $Report.Tabs) {
            $Tab.Cards | Should -BeGreaterThan 0
            $Tab.Height | Should -BeGreaterThan 0
        }
    }

    It 'Should stay open when the handler of a button fails, and log the error' {
        $Report.OpenAfterFailure | Should -BeTrue
        $Report.TextAfterFailure | Should -Match 'Unexpected error: .*SMOKE_TEST_FAILURE'
    }

    It 'Should tell a screen reader what the progress bar, the log and each checkbox are' {
        $Report.ProgressBarName | Should -BeExactly 'Progress'
        $Report.LogName | Should -BeExactly 'Log'
        foreach ($Tab in $Report.Tabs) {
            $Tab.CheckBoxNames | Should -Not -BeNullOrEmpty
            $Tab.CheckBoxNames | Should -Not -Contain ''
            @($Tab.CheckBoxNames | Group-Object | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name }) | Should -BeNullOrEmpty
        }
    }
}
