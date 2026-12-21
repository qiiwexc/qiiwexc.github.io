BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')
}

Describe 'Move-OutOfAppDirectory' {
    BeforeEach {
        [String]$TestRoot = "$TestDrive\$([Guid]::NewGuid())"
        [String]$TestAppDir = "$TestRoot\app"
        [String]$TestUserDir = "$TestRoot\user"
        $Null = New-Item -ItemType Directory $TestAppDir, $TestUserDir

        $Null = New-Item -ItemType File "$TestAppDir\TEST_FILE" -Value 'NEW'
        $Null = New-Item -ItemType File -Force "$TestAppDir\TEST_FOLDER\Nested\TEST_NESTED_FILE" -Value 'NESTED'
    }

    It 'Should move a file' {
        Move-OutOfAppDirectory "$TestAppDir\TEST_FILE" "$TestUserDir\TEST_FILE"

        Get-Content "$TestUserDir\TEST_FILE" | Should -BeExactly 'NEW'
        "$TestAppDir\TEST_FILE" | Should -Not -Exist
        @(Get-ChildItem $TestUserDir) | Should -HaveCount 1
    }

    It 'Should move a folder' {
        Move-OutOfAppDirectory "$TestAppDir\TEST_FOLDER" "$TestUserDir\TEST_FOLDER"

        Get-Content "$TestUserDir\TEST_FOLDER\Nested\TEST_NESTED_FILE" | Should -BeExactly 'NESTED'
        "$TestAppDir\TEST_FOLDER" | Should -Not -Exist
        @(Get-ChildItem $TestUserDir) | Should -HaveCount 1
    }

    It 'Should replace a previous file' {
        $Null = New-Item -ItemType File "$TestUserDir\TEST_FILE" -Value 'OLD'

        Move-OutOfAppDirectory "$TestAppDir\TEST_FILE" "$TestUserDir\TEST_FILE"

        Get-Content "$TestUserDir\TEST_FILE" | Should -BeExactly 'NEW'
    }

    It "Should leave the permissions of the app's folder behind" {
        # Guests: nobody that a folder of the tests' would give access to
        Set-Variable -Option Constant Guests ([Security.Principal.SecurityIdentifier]::new('S-1-5-32-546'))
        Set-Variable -Option Constant Acl ([Security.AccessControl.DirectorySecurity](Get-Acl $TestAppDir))
        $Acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new($Guests, 'Read', 'ContainerInherit, ObjectInherit', 'None', 'Allow'))
        [IO.Directory]::SetAccessControl($TestAppDir, $Acl)
        function Test-GuestAccess([String]$Path) {
            return [Bool]@((Get-Acl $Path).GetAccessRules($True, $True, [Security.Principal.SecurityIdentifier]) | Where-Object { $_.IdentityReference -eq $Guests })
        }
        Test-GuestAccess "$TestAppDir\TEST_FILE" | Should -BeTrue

        Move-OutOfAppDirectory "$TestAppDir\TEST_FILE" "$TestUserDir\TEST_FILE"
        Move-OutOfAppDirectory "$TestAppDir\TEST_FOLDER" "$TestUserDir\TEST_FOLDER"

        Test-GuestAccess "$TestUserDir\TEST_FILE" | Should -BeFalse
        Test-GuestAccess "$TestUserDir\TEST_FOLDER" | Should -BeFalse
        Test-GuestAccess "$TestUserDir\TEST_FOLDER\Nested\TEST_NESTED_FILE" | Should -BeFalse
    }

    It 'Should start over from what an interrupted copy left' {
        $Null = New-Item -ItemType File -Force "$TestUserDir\TEST_FOLDER.partial\STALE_FILE"

        Move-OutOfAppDirectory "$TestAppDir\TEST_FOLDER" "$TestUserDir\TEST_FOLDER"

        "$TestUserDir\TEST_FOLDER\Nested\TEST_NESTED_FILE" | Should -Exist
        "$TestUserDir\TEST_FOLDER\STALE_FILE" | Should -Not -Exist
        "$TestUserDir\TEST_FOLDER.partial" | Should -Not -Exist
    }

    It 'Should keep the previous file when <Command> fails' -ForEach @(
        @{ Command = 'Copy-Item' }
        @{ Command = 'Move-Item' }
    ) {
        Mock $Command { throw $TestException }
        $Null = New-Item -ItemType File "$TestUserDir\TEST_FILE" -Value 'OLD'

        { Move-OutOfAppDirectory "$TestAppDir\TEST_FILE" "$TestUserDir\TEST_FILE" } | Should -Throw $TestException

        Get-Content "$TestUserDir\TEST_FILE" | Should -BeExactly 'OLD'
        Get-Content "$TestAppDir\TEST_FILE" | Should -BeExactly 'NEW'
        @(Get-ChildItem $TestUserDir) | Should -HaveCount 1
    }
}
