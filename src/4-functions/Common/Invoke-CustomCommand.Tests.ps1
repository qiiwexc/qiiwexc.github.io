BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant PATH_SYSTEM_32 ([String]'TEST_PATH_SYSTEM_32')

    Set-Variable -Option Constant TestCommand ([String]'TEST_COMMAND')
    Set-Variable -Option Constant TestPowerShell ([String]"$PATH_SYSTEM_32\WindowsPowerShell\v1.0\powershell.exe")
}

Describe 'Invoke-CustomCommand' {
    BeforeAll {
        Mock Start-Process {}
    }

    It 'Should invoke Start-Process with normal privileges and window' {
        Invoke-CustomCommand $TestCommand

        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Start-Process -Exactly 1 -ParameterFilter {
            $FilePath -eq $TestPowerShell -and
            $ArgumentList -eq "-NoProfile -Command $TestCommand" -and
            $Verb -eq 'Open' -and
            $WindowStyle -eq 'Normal'
        }
    }

    It 'Should invoke Start-Process with elevated privileges and window' {
        Invoke-CustomCommand $TestCommand -Elevated

        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Start-Process -Exactly 1 -ParameterFilter {
            $FilePath -eq $TestPowerShell -and
            $ArgumentList -eq "-NoProfile -Command $TestCommand" -and
            $Verb -eq 'RunAs' -and
            $WindowStyle -eq 'Normal'
        }
    }

    It 'Should invoke Start-Process with normal privileges and hidden window' {
        Invoke-CustomCommand $TestCommand -HideWindow

        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Start-Process -Exactly 1 -ParameterFilter {
            $FilePath -eq $TestPowerShell -and
            $ArgumentList -eq "-NoProfile -Command $TestCommand" -and
            $Verb -eq 'Open' -and
            $WindowStyle -eq 'Hidden'
        }
    }

    It 'Should handle Start-Process failure' {
        Mock Start-Process { throw $TestException }

        { Invoke-CustomCommand $TestCommand } | Should -Throw $TestException

        Should -Invoke Start-Process -Exactly 1
    }
}
