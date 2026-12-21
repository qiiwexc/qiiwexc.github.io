BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant TestFilePath ([String]'TEST_FILE_PATH')
}

Describe 'Remove-File' {
    BeforeAll {
        Mock Test-Path { return $True }
        Mock Remove-Item {}
    }

    It 'Should remove existing file' {
        Remove-File $TestFilePath

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Test-Path -Exactly 1 -ParameterFilter { $LiteralPath -eq $TestFilePath }
        Should -Invoke Remove-Item -Exactly 1
        Should -Invoke Remove-Item -Exactly 1 -ParameterFilter {
            $LiteralPath -eq $TestFilePath -and
            $Force -eq $True
        }
    }

    It 'Should remove existing file silently' {
        Remove-File $TestFilePath -Silent

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Remove-Item -Exactly 1
    }

    It 'Should skip missing file' {
        Mock Test-Path { return $False }

        Remove-File $TestFilePath

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Remove-Item -Exactly 0
    }

    It 'Should handle Test-Path failure' {
        Mock Test-Path { throw $TestException }

        { Remove-File $TestFilePath } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Remove-Item -Exactly 0
    }

    It 'Should handle Remove-Item failure' {
        Mock Remove-Item { throw $TestException }

        { Remove-File $TestFilePath } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Remove-Item -Exactly 1
    }
}

Describe 'Remove-File with square brackets in the path' {
    It 'Should remove that file and no other' {
        Set-Variable -Option Constant TestRoot ([String](Get-Item 'TestDrive:\').FullName)
        foreach ($Name in 'file [ab].txt', 'file a.txt') {
            [IO.File]::WriteAllText("$TestRoot\$Name", 'TEST_CONTENT')
        }

        Remove-File "$TestRoot\file [ab].txt"

        @(Get-ChildItem -LiteralPath $TestRoot).Name | Should -BeExactly 'file a.txt'
    }
}
