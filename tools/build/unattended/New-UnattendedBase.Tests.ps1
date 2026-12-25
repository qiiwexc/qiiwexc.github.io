BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\..\..\common\Read-TextFile.ps1"
    . "$PSScriptRoot\..\..\common\Write-TextFile.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant TestTemplatesPath ([String]'TEST_TEMPLATES_PATH')
    Set-Variable -Option Constant TestBaseFilePath ([String]'TEST_BASE_FILE_PATH')

    Set-Variable -Option Constant TestTemplateFileFilePath ([String]"$TestTemplatesPath\autounattend.xml")

    Set-Variable -Option Constant TestContextMenuKey ([String]'reg.exe add "HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32" /ve /f;')
    Set-Variable -Option Constant TestSecondContextMenuKey ([String]'reg.exe add "HKCU\Software\Classes\CLSID\{51668040-5e31-4023-bbe3-149163bd80f1}\InprocServer32" /ve /f;')

    Set-Variable -Option Constant TestTemplateFileContent ([String]"Windows Registry Editor Version 5.00`r`n`r`n<ExtractScript><HideOnlineAccountScreens>false</HideOnlineAccountScreens></ExtractScript>`n`t`t<File path=`"C:\Windows\Setup\Scripts\RemovePackage.ps1`">`n`$selectors = @(`n`t'Test1'`n`t'Test2'`n);`n`t`t</File>`n`t{`n`t`t$TestContextMenuKey`n`t};`n")
}

Describe 'New-UnattendedBase' {
    BeforeAll {
        Mock Read-TextFile { return $TestTemplateFileContent }
        Mock Write-TextFile {}
    }

    It 'Should create unattended base file' {
        Set-Variable -Option Constant Result (New-UnattendedBase $TestTemplatesPath $TestBaseFilePath)

        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestTemplateFileFilePath }
        Should -Invoke Write-TextFile -Exactly 1
        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter {
            $Path -eq $TestBaseFilePath -and
            $Content -match "^<!-- Version: {VERSION} -->`n" -and
            $Content -notmatch "`t" -and
            $Content -match "Windows Registry Editor Version 5\.00`r`n`r`n" -and
            $Content -notmatch '<HideOnlineAccountScreens>false</HideOnlineAccountScreens>' -and
            $Content -match '<HideOnlineAccountScreens>true</HideOnlineAccountScreens>' -and
            $Content -notmatch 'C:\\Windows\\Setup\\Scripts\\' -and
            $Content -match 'C:\\Windows\\Setup\\' -and
            $Content -notmatch 'Test1' -and
            $Content -notmatch 'Test2' -and
            $Content -match 'C:\\Windows\\Setup\\AppAssociations.xml' -and
            $Content -match '{CONFIG_APP_ASSOCIATIONS}'
        }
    }

    It 'Should put the version comment after the XML declaration' {
        Mock Read-TextFile { return "<?xml version=`"1.0`" encoding=`"utf-8`"?>`n<unattend>$TestTemplateFileContent</unattend>`n" }

        New-UnattendedBase $TestTemplatesPath $TestBaseFilePath

        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter {
            $Content -match "^<\?xml version=`"1\.0`" encoding=`"utf-8`"\?>`n<!-- Version: {VERSION} -->`n<unattend>"
        }
    }

    It 'Should add the second classic context menu key after the first' {
        New-UnattendedBase $TestTemplatesPath $TestBaseFilePath

        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter {
            $Content.Replace("`r`n", "`n").Contains("  {`n    $TestContextMenuKey`n    $TestSecondContextMenuKey`n  };")
        }
    }

    It 'Should fail when the template no longer contains <Anchor>' -ForEach @(
        @{ Anchor = '</ExtractScript>' }
        @{ Anchor = 'C:\Windows\Setup\Scripts\' }
        @{ Anchor = 'HideOnlineAccountScreens>false</HideOnlineAccountScreens' }
        @{ Anchor = 'reg.exe add "HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32" /ve /f;' }
    ) {
        Mock Read-TextFile { return $TestTemplateFileContent.Replace($Anchor, 'TEST_RENAMED') }

        { New-UnattendedBase $TestTemplatesPath $TestBaseFilePath } | Should -Throw "*no longer contains '$Anchor'*"

        Should -Invoke Write-TextFile -Exactly 0
    }

    It 'Should fail when the package list to replace is missing' {
        # Older generator versions named the script RemovePackages.ps1
        Mock Read-TextFile { return $TestTemplateFileContent.Replace('RemovePackage.ps1', 'RemovePackages.ps1') }

        { New-UnattendedBase $TestTemplatesPath $TestBaseFilePath } | Should -Throw '*no longer matches*exactly once*'

        Should -Invoke Write-TextFile -Exactly 0
    }

    It 'Should fail when there is more than one package list to replace' {
        Mock Read-TextFile { return $TestTemplateFileContent + $TestTemplateFileContent.Substring($TestTemplateFileContent.IndexOf('<File')) }

        { New-UnattendedBase $TestTemplatesPath $TestBaseFilePath } | Should -Throw '*no longer matches*exactly once*'

        Should -Invoke Write-TextFile -Exactly 0
    }

    It 'Should handle Read-TextFile failure' {
        Mock Read-TextFile { throw $TestException }

        { New-UnattendedBase $TestTemplatesPath $TestBaseFilePath } | Should -Throw $TestException

        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Write-TextFile -Exactly 0
    }

    It 'Should handle Write-TextFile failure' {
        Mock Write-TextFile { throw $TestException }

        { New-UnattendedBase $TestTemplatesPath $TestBaseFilePath } | Should -Throw $TestException

        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Write-TextFile -Exactly 1
    }
}
