BeforeDiscovery {
    # Only an elevated process can create a folder that belongs to the administrators, as the app does. CI runs elevated
    Set-Variable -Option Constant IsElevated ([Bool]([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
}

BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')
}

Describe 'Initialize-AppDirectory' {
    BeforeEach {
        [String]$PATH_APP_DIR = "$TestDrive\$([Guid]::NewGuid())"
    }

    It 'Should create the folder so that only the system and administrators can write to it' -Skip:(-not $IsElevated) {
        Initialize-AppDirectory

        Set-Variable -Option Constant Acl ([Security.AccessControl.DirectorySecurity](Get-Acl -LiteralPath $PATH_APP_DIR))
        $Acl.GetOwner([Security.Principal.SecurityIdentifier]).Value | Should -BeExactly 'S-1-5-32-544'
        $Acl.AreAccessRulesProtected | Should -BeTrue

        Set-Variable -Option Constant Rules ([Object[]]@($Acl.GetAccessRules($True, $True, [Security.Principal.SecurityIdentifier])))
        @($Rules | ForEach-Object { $_.AccessControlType } | Select-Object -Unique) | Should -BeExactly @('Allow')
        @($Rules | Where-Object { $_.FileSystemRights -eq 'FullControl' } | ForEach-Object { $_.IdentityReference.Value } | Sort-Object) | Should -BeExactly @('S-1-5-18', 'S-1-5-32-544')
        # Users, and the owner of a file in the folder
        @($Rules | Where-Object { $_.FileSystemRights -eq 'ReadAndExecute, Synchronize' } | ForEach-Object { $_.IdentityReference.Value } | Sort-Object) | Should -BeExactly @('S-1-3-4', 'S-1-5-32-545')
        $Rules | Should -HaveCount 4
    }

    It 'Should do nothing when the folder has already been created' {
        Mock Test-AdministratorOwned { return $True }
        $Null = New-Item -ItemType File -Force "$PATH_APP_DIR\TEST_DOWNLOAD"

        Initialize-AppDirectory

        "$PATH_APP_DIR\TEST_DOWNLOAD" | Should -Exist
        Should -Invoke Test-AdministratorOwned -Exactly 1 -ParameterFilter { $Path -eq $PATH_APP_DIR }
    }

    It 'Should refuse a folder that another program has created' {
        Mock Test-AdministratorOwned { return $False }
        $Null = New-Item -ItemType Directory $PATH_APP_DIR

        { Initialize-AppDirectory } | Should -Throw '*was created by another program'
    }

    It 'Should handle Test-AdministratorOwned failure' {
        Mock Test-AdministratorOwned { throw $TestException }
        $Null = New-Item -ItemType Directory $PATH_APP_DIR

        { Initialize-AppDirectory } | Should -Throw $TestException
    }
}

Describe 'Test-AdministratorOwned' {
    It 'Should tell a folder owned by <Owner>' -ForEach @(
        @{ Owner = 'the administrators'; Sid = 'S-1-5-32-544'; Expected = $True }
        @{ Owner = 'a user'; Sid = 'S-1-5-21-1-2-3-1001'; Expected = $False }
    ) {
        Mock Get-Acl {
            $Acl = [Security.AccessControl.DirectorySecurity]::new()
            $Acl.SetOwner([Security.Principal.SecurityIdentifier]::new($Sid))
            return $Acl
        }

        Test-AdministratorOwned 'TEST_PATH' | Should -Be $Expected

        Should -Invoke Get-Acl -Exactly 1 -ParameterFilter { $LiteralPath -eq 'TEST_PATH' }
    }
}
