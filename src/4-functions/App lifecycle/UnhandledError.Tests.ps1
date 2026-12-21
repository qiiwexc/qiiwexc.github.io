BeforeAll {
    Add-Type -AssemblyName WindowsBase

    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\Logger.ps1"
}

Describe 'Write-UnhandledError' {
    BeforeAll {
        Mock Write-LogError {}
        Mock Write-Host {}
    }

    It 'Should log the error' {
        Write-UnhandledError 'TEST_FAILURE'

        Should -Invoke Write-LogError -Exactly 1
        Should -Invoke Write-LogError -Exactly 1 -ParameterFilter { $Message -eq 'Unexpected error: TEST_FAILURE' }
        Should -Invoke Write-Host -Exactly 0
    }

    It 'Should not fail when the log does' {
        Mock Write-LogError { throw 'LOG_FAILURE' }

        { Write-UnhandledError 'TEST_FAILURE' } | Should -Not -Throw

        Should -Invoke Write-Host -Exactly 1
        Should -Invoke Write-Host -Exactly 1 -ParameterFilter { $Object -match 'TEST_FAILURE.*LOG_FAILURE' }
    }
}

Describe 'Add-UnhandledErrorHandler' {
    BeforeAll {
        # A thread has one dispatcher, and the handler stays on it, so it runs on the thread of a runspace of its own. The
        # dispatcher runs inside a 'try', as the window does, for only there does PowerShell raise a handler's error
        function Invoke-FailingHandler {
            param(
                [Switch]$WithoutHandler
            )

            Set-Variable -Option Constant Runspace ([Management.Automation.Runspaces.Runspace][RunspaceFactory]::CreateRunspace())
            $Runspace.ApartmentState = 'STA'
            $Runspace.ThreadOptions = 'ReuseThread'
            $Runspace.Open()

            Set-Variable -Option Constant Shell ([PowerShell]::Create())
            $Shell.Runspace = $Runspace
            [Void]$Shell.AddScript({
                    param([String]$SourcePath, [Bool]$WithoutHandler)

                    Add-Type -AssemblyName WindowsBase
                    . $SourcePath

                    $script:Result = [PSCustomObject]@{ Messages = @(); RanOn = $False; Raised = '' }
                    function Write-LogError([String]$Message) { $script:Result.Messages += $Message }

                    $script:Frame = [Windows.Threading.DispatcherFrame]::new()
                    $Dispatcher = [Windows.Threading.Dispatcher]::CurrentDispatcher
                    if (-not $WithoutHandler) {
                        Add-UnhandledErrorHandler $Dispatcher
                    }

                    $Null = $Dispatcher.BeginInvoke([Action] { throw 'TEST_FAILURE' })
                    $Null = $Dispatcher.BeginInvoke([Action] { $script:Result.RanOn = $True; $script:Frame.Continue = $False })
                    try {
                        [Windows.Threading.Dispatcher]::PushFrame($script:Frame)
                    } catch {
                        $script:Result.Raised = "$_"
                    }

                    $script:Result
                }).AddArgument($SourcePath).AddArgument([Bool]$WithoutHandler)

            try {
                return $Shell.Invoke()[0]
            } finally {
                $Shell.Dispose()
                $Runspace.Dispose()
            }
        }

        Set-Variable -Option Constant SourcePath ([String]$PSCommandPath.Replace('.Tests.ps1', '.ps1'))
    }

    It 'Should log the error of a handler, and keep the window running' {
        Set-Variable -Option Constant Result ([PSCustomObject](Invoke-FailingHandler))

        $Result.Raised | Should -BeNullOrEmpty
        $Result.RanOn | Should -BeTrue
        $Result.Messages | Should -HaveCount 1
        $Result.Messages[0] | Should -Match '^Unexpected error: .*TEST_FAILURE'
    }

    It 'Should be needed: without it the error of a handler ends the window' {
        Set-Variable -Option Constant Result ([PSCustomObject](Invoke-FailingHandler -WithoutHandler))

        $Result.Raised | Should -Match 'TEST_FAILURE'
        $Result.RanOn | Should -BeFalse
    }
}
