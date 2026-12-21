BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')
}

Describe 'Test-ChkDskIsScheduled' {
    It 'Should return <Expected> when Windows runs <Case> before it starts' -ForEach @(
        @{ Case = 'only its usual check'; Programs = @('autocheck autochk *'); Expected = $False }
        @{ Case = 'a check of the system drive'; Programs = @("autocheck autochk /r \??\$env:SystemDrive", 'autocheck autochk *'); Expected = $True }
        @{ Case = 'a check of another drive'; Programs = @('autocheck autochk /r \??\1:', 'autocheck autochk *'); Expected = $False }
        @{ Case = 'nothing'; Programs = @(); Expected = $False }
    ) {
        Mock Get-ItemPropertyValue { return $Programs }

        Test-ChkDskIsScheduled | Should -BeExactly $Expected

        Should -Invoke Get-ItemPropertyValue -Exactly 1 -ParameterFilter { $Name -eq 'BootExecute' }
    }

    It 'Should handle Get-ItemPropertyValue failure' {
        Mock Get-ItemPropertyValue { throw 'TEST_EXCEPTION' }

        { Test-ChkDskIsScheduled } | Should -Throw 'TEST_EXCEPTION'
    }
}
