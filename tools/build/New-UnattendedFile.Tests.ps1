BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    Set-Variable -Option Constant BuilderPath ([String]$PSScriptRoot)

    . "$PSScriptRoot\..\common\Progressbar.ps1"
    . "$PSScriptRoot\..\common\Read-TextFile.ps1"
    . "$PSScriptRoot\..\common\Write-TextFile.ps1"
    . "$BuilderPath\unattended\Assert-UnattendedFile.ps1"
    . "$BuilderPath\unattended\New-UnattendedBase.ps1"
    . "$BuilderPath\unattended\Set-AppRemovalList.ps1"
    . "$BuilderPath\unattended\Set-InlineFiles.ps1"
    . "$BuilderPath\unattended\Set-LocaleSettings.ps1"
    . "$BuilderPath\unattended\Set-MalwareProtectionConfiguration.ps1"
    . "$BuilderPath\unattended\Set-PowerSchemeConfiguration.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant TestVersion ([Version]'1.2.3')
    Set-Variable -Option Constant TestSourcePath ([String]'TEST_SOURCE_PATH')
    Set-Variable -Option Constant TestTemplatesPath ([String]'TEST_TEMPLATES_PATH')
    Set-Variable -Option Constant TestBuildPath ([String]'TEST_BUILD_PATH')
    Set-Variable -Option Constant TestVmPath ([String]'TEST_VM_PATH')

    Set-Variable -Option Constant LocaleEnglish ([String]'English')
    Set-Variable -Option Constant LocaleRussian ([String]'Russian')

    Set-Variable -Option Constant NonLocalizedFileName ([String]'autounattend.xml')
    Set-Variable -Option Constant TestFileNameRussian ([String]'autounattend-Russian.xml')
    Set-Variable -Option Constant TestFileNameEnglish ([String]'autounattend-English.xml')

    Set-Variable -Option Constant TestConfigsPath ([String]"$TestSourcePath\3-configs")
    Set-Variable -Option Constant TestResourcesPath ([String]'TEST_RESOURCES_PATH')
    Set-Variable -Option Constant TestBaseFilePath ([String]"$TestBuildPath\$NonLocalizedFileName")
    Set-Variable -Option Constant TestVmFilePath ([String]"$TestVmPath\unattend\$NonLocalizedFileName")
    Set-Variable -Option Constant TestBuildFileNameRussian ([String]"$TestBuildPath\$TestFileNameRussian")
    Set-Variable -Option Constant TestBuildFileNameEnglish ([String]"$TestBuildPath\$TestFileNameEnglish")

    Set-Variable -Option Constant TestSetLocaleSettingsResult ([String]'TEST_SET_LOCALE_SETTINGS_RESULT')
    Set-Variable -Option Constant TestSetAppRemovalListResult ([String]'TEST_SET_APP_REMOVAL_LIST_RESULT')
    Set-Variable -Option Constant TestSetWindowsSecurityConfigurationResult ([String]'TEST_SET_WINDOWS_SECURITY_CONFIGURATION_RESULT')
    Set-Variable -Option Constant TestSetPowerSchemeConfigurationResult ([String]'TEST_SET_POWER_SCHEME_CONFIGURATION_RESULT')
    Set-Variable -Option Constant TestSetInlineFilesResult ([String]'TEST_SET_INLINE_FILES_RESULT')

    Set-Variable -Option Constant TestTemplateContent ([String]'TEST_TEMPLATE_CONTENT')
    Set-Variable -Option Constant TestBuildFileContent ([String]"      <ImageInstall>
        TEST_BUILD_FILE_CONTENT_1
    </ImageInstall>
    <UserAccounts>
        TEST_BUILD_FILE_CONTENT_2
    </UserAccounts>
    <AutoLogon>
        TEST_BUILD_FILE_CONTENT_3
    </AutoLogon>
    <RunSynchronousCommand wcm:action=`"add`">
        diskpart TEST_BUILD_FILE_CONTENT_4
    </RunSynchronousCommand>
    <File path=`"C:\Windows\Setup\VBoxGuestAdditions.ps1`">
        TEST_BUILD_FILE_CONTENT_5
    </File>
    <File path=`"C:\Windows\Setup\FirstLogon.ps1`">
  {
    &amp; 'C:\Windows\Setup\VBoxGuestAdditions.ps1';
  };
  {
    Set-ItemProperty -LiteralPath 'Registry::HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -Name 'AutoLogonCount' -Type 'DWord' -Force -Value 0;
  };
    </File>")
    Set-Variable -Option Constant TestDistFileContent ([String]"
    <File path=`"C:\Windows\Setup\FirstLogon.ps1`">
    </File>")
}

Describe 'New-UnattendedFile' {
    BeforeAll {
        Mock New-Activity {}
        Mock Write-ActivityProgress {}
        Mock New-UnattendedBase {}
        Mock Read-TextFile { return $TestTemplateContent } -ParameterFilter { $Path -eq $TestBaseFilePath }
        Mock Set-LocaleSettings { return $TestSetLocaleSettingsResult }
        Mock Set-AppRemovalList { return $TestSetAppRemovalListResult }
        Mock Set-MalwareProtectionConfiguration { return $TestSetWindowsSecurityConfigurationResult }
        Mock Set-PowerSchemeConfiguration { return $TestSetPowerSchemeConfigurationResult }
        Mock Set-InlineFiles { return $TestSetInlineFilesResult }
        Mock Write-TextFile {} -ParameterFilter { $Path -eq $TestBuildFileNameRussian }
        Mock Write-TextFile {} -ParameterFilter { $Path -eq $TestBuildFileNameEnglish }
        Mock New-Item {}
        Mock Copy-Item {}
        Mock Read-TextFile { return $TestBuildFileContent } -ParameterFilter { $Path -eq $TestBuildFileNameRussian }
        Mock Read-TextFile { return $TestBuildFileContent } -ParameterFilter { $Path -eq $TestBuildFileNameEnglish }
        Mock Write-TextFile {} -ParameterFilter { $Path -eq $TestBuildFileNameRussian }
        Mock Write-TextFile {} -ParameterFilter { $Path -eq $TestBuildFileNameEnglish }
        Mock Assert-UnattendedFile {}
        Mock Write-ActivityCompleted {}
    }

    It 'Should check each published file after removing the development-only sections' {
        New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath

        Should -Invoke Assert-UnattendedFile -Exactly 2
        Should -Invoke Assert-UnattendedFile -Exactly 1 -ParameterFilter {
            $FileName -eq $TestFileNameEnglish -and
            $Content -eq $TestDistFileContent
        }
        Should -Invoke Assert-UnattendedFile -Exactly 1 -ParameterFilter {
            $FileName -eq $TestFileNameRussian -and
            $Content -eq $TestDistFileContent
        }
    }

    It 'Should not publish a file that fails the check' {
        Mock Assert-UnattendedFile { throw $TestException }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke Write-TextFile -Exactly 0 -ParameterFilter { $Content -eq $TestDistFileContent }
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should create unattended files' {
        New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1 -ParameterFilter {
            $TemplatesPath -eq $TestTemplatesPath -and
            $BaseFile -eq $TestBaseFilePath
        }
        Should -Invoke Read-TextFile -Exactly 3
        Should -Invoke Read-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestBaseFilePath }
        Should -Invoke Set-LocaleSettings -Exactly 2
        Should -Invoke Set-LocaleSettings -Exactly 1 -ParameterFilter {
            $Locale -eq $LocaleEnglish -and
            $TemplateContent -eq $TestTemplateContent
        }
        Should -Invoke Set-LocaleSettings -Exactly 1 -ParameterFilter {
            $Locale -eq $LocaleRussian -and
            $TemplateContent -eq $TestTemplateContent
        }
        Should -Invoke Set-AppRemovalList -Exactly 2
        Should -Invoke Set-AppRemovalList -Exactly 2 -ParameterFilter {
            $ConfigsPath -eq $TestConfigsPath -and
            $TemplateContent -eq $TestSetLocaleSettingsResult
        }
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 2
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 2 -ParameterFilter {
            $SourcePath -eq $TestSourcePath -and
            $TemplateContent -eq $TestSetAppRemovalListResult
        }
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 2
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 2 -ParameterFilter {
            $ConfigsPath -eq $TestConfigsPath -and
            $TemplateContent -eq $TestSetWindowsSecurityConfigurationResult
        }
        Should -Invoke Set-InlineFiles -Exactly 2
        Should -Invoke Set-InlineFiles -Exactly 1 -ParameterFilter {
            $Locale -eq $LocaleEnglish -and
            $ConfigsPath -eq $TestConfigsPath -and
            $ResourcesPath -eq $TestResourcesPath -and
            $TemplateContent -eq $TestSetPowerSchemeConfigurationResult
        }
        Should -Invoke Set-InlineFiles -Exactly 1 -ParameterFilter {
            $Locale -eq $LocaleRussian -and
            $ConfigsPath -eq $TestConfigsPath -and
            $ResourcesPath -eq $TestResourcesPath -and
            $TemplateContent -eq $TestSetPowerSchemeConfigurationResult
        }
        Should -Invoke Write-TextFile -Exactly 4
        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter {
            $Path -eq $TestBuildFileNameRussian -and
            $Content -eq $TestSetInlineFilesResult -and
            -not $PesterBoundParameters.ContainsKey('Normalize')
        }
        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter {
            $Path -eq $TestBuildFileNameEnglish -and
            $Content -eq $TestSetInlineFilesResult -and
            -not $PesterBoundParameters.ContainsKey('Normalize')
        }
        Should -Invoke New-Item -Exactly 1
        Should -Invoke New-Item -Exactly 1 -ParameterFilter {
            $Path -eq "$TestVmPath\unattend" -and
            $ItemType -eq 'Directory'
        }
        Should -Invoke Copy-Item -Exactly 1
        Should -Invoke Copy-Item -Exactly 1 -ParameterFilter {
            $Path -eq $TestBuildFileNameEnglish -and
            $Destination -eq $TestVmFilePath
        }
        Should -Invoke Read-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestBuildFileNameEnglish }
        Should -Invoke Read-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestBuildFileNameRussian }
        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter {
            $Path -eq $TestBuildFileNameEnglish -and
            $Content -eq $TestDistFileContent -and
            -not $PesterBoundParameters.ContainsKey('Normalize')
        }
        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter {
            $Path -eq $TestBuildFileNameRussian -and
            $Content -eq $TestDistFileContent -and
            -not $PesterBoundParameters.ContainsKey('Normalize')
        }
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should skip copying to VM path in CI mode' {
        New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath -CI

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 3
        Should -Invoke Set-LocaleSettings -Exactly 2
        Should -Invoke Set-AppRemovalList -Exactly 2
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 2
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 2
        Should -Invoke Set-InlineFiles -Exactly 2
        Should -Invoke Write-TextFile -Exactly 4
        Should -Invoke New-Item -Exactly 0
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 1
    }

    It 'Should handle New-UnattendedBase failure' {
        Mock New-UnattendedBase { throw $TestException }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 0
        Should -Invoke Set-LocaleSettings -Exactly 0
        Should -Invoke Set-AppRemovalList -Exactly 0
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-InlineFiles -Exactly 0
        Should -Invoke Write-TextFile -Exactly 0
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Read-TextFile failure when reading base file' {
        Mock Read-TextFile { throw $TestException } -ParameterFilter { $Path -eq $TestBaseFilePath }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestBaseFilePath }
        Should -Invoke Set-LocaleSettings -Exactly 0
        Should -Invoke Set-AppRemovalList -Exactly 0
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-InlineFiles -Exactly 0
        Should -Invoke Write-TextFile -Exactly 0
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Set-LocaleSettings failure' {
        Mock Set-LocaleSettings { throw $TestException }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Set-LocaleSettings -Exactly 1
        Should -Invoke Set-AppRemovalList -Exactly 0
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-InlineFiles -Exactly 0
        Should -Invoke Write-TextFile -Exactly 0
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Set-AppRemovalList failure' {
        Mock Set-AppRemovalList { throw $TestException }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Set-LocaleSettings -Exactly 1
        Should -Invoke Set-AppRemovalList -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 0
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-InlineFiles -Exactly 0
        Should -Invoke Write-TextFile -Exactly 0
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Set-MalwareProtectionConfiguration failure' {
        Mock Set-MalwareProtectionConfiguration { throw $TestException }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Set-LocaleSettings -Exactly 1
        Should -Invoke Set-AppRemovalList -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 1
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 0
        Should -Invoke Set-InlineFiles -Exactly 0
        Should -Invoke Write-TextFile -Exactly 0
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Set-PowerSchemeConfiguration failure' {
        Mock Set-PowerSchemeConfiguration { throw $TestException }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Set-LocaleSettings -Exactly 1
        Should -Invoke Set-AppRemovalList -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 1
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 1
        Should -Invoke Set-InlineFiles -Exactly 0
        Should -Invoke Write-TextFile -Exactly 0
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Set-InlineFiles failure' {
        Mock Set-InlineFiles { throw $TestException }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Set-LocaleSettings -Exactly 1
        Should -Invoke Set-AppRemovalList -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 1
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 1
        Should -Invoke Set-InlineFiles -Exactly 1
        Should -Invoke Write-TextFile -Exactly 0
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Write-TextFile failure when writing English build file' {
        Mock Write-TextFile { throw $TestException } -ParameterFilter { $Path -eq $TestBuildFileNameEnglish }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Set-LocaleSettings -Exactly 1
        Should -Invoke Set-AppRemovalList -Exactly 1
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 1
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 1
        Should -Invoke Set-InlineFiles -Exactly 1
        Should -Invoke Write-TextFile -Exactly 1
        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestBuildFileNameEnglish }
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Write-TextFile failure when writing Russian build file' {
        Mock Write-TextFile { throw $TestException } -ParameterFilter { $Path -eq $TestBuildFileNameRussian }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Set-LocaleSettings -Exactly 2
        Should -Invoke Set-AppRemovalList -Exactly 2
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 2
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 2
        Should -Invoke Set-InlineFiles -Exactly 2
        Should -Invoke Write-TextFile -Exactly 2
        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestBuildFileNameRussian }
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle New-Item failure' {
        Mock New-Item { throw $TestException }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke Set-InlineFiles -Exactly 2
        Should -Invoke Write-TextFile -Exactly 2
        Should -Invoke New-Item -Exactly 1
        Should -Invoke Copy-Item -Exactly 0
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Copy-Item failure' {
        Mock Copy-Item { throw $TestException }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1
        Should -Invoke Set-LocaleSettings -Exactly 2
        Should -Invoke Set-AppRemovalList -Exactly 2
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 2
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 2
        Should -Invoke Set-InlineFiles -Exactly 2
        Should -Invoke Write-TextFile -Exactly 2
        Should -Invoke Copy-Item -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Read-TextFile failure when reading English build file' {
        Mock Read-TextFile { throw $TestException } -ParameterFilter { $Path -eq $TestBuildFileNameEnglish }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 2
        Should -Invoke Set-LocaleSettings -Exactly 2
        Should -Invoke Set-AppRemovalList -Exactly 2
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 2
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 2
        Should -Invoke Set-InlineFiles -Exactly 2
        Should -Invoke Write-TextFile -Exactly 2
        Should -Invoke Copy-Item -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestBuildFileNameEnglish }
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }

    It 'Should handle Read-TextFile failure when reading Russian build file' {
        Mock Read-TextFile { throw $TestException } -ParameterFilter { $Path -eq $TestBuildFileNameRussian }

        { New-UnattendedFile $TestVersion $BuilderPath $TestSourcePath $TestResourcesPath $TestTemplatesPath $TestBuildPath $TestVmPath } | Should -Throw $TestException

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke New-UnattendedBase -Exactly 1
        Should -Invoke Read-TextFile -Exactly 3
        Should -Invoke Set-LocaleSettings -Exactly 2
        Should -Invoke Set-AppRemovalList -Exactly 2
        Should -Invoke Set-MalwareProtectionConfiguration -Exactly 2
        Should -Invoke Set-PowerSchemeConfiguration -Exactly 2
        Should -Invoke Set-InlineFiles -Exactly 2
        Should -Invoke Write-TextFile -Exactly 3
        Should -Invoke Copy-Item -Exactly 1
        Should -Invoke Read-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestBuildFileNameRussian }
        Should -Invoke Write-TextFile -Exactly 2 -ParameterFilter { $Path -eq $TestBuildFileNameEnglish }
        Should -Invoke Write-TextFile -Exactly 1 -ParameterFilter { $Path -eq $TestBuildFileNameRussian }
        Should -Invoke Write-ActivityCompleted -Exactly 0
    }
}

Describe 'New-UnattendedFile with the real template' {
    BeforeAll {
        . "$PSScriptRoot\..\common\Read-JsonFile.ps1"

        Mock New-Activity {}
        Mock Write-ActivityProgress {}
        Mock Write-ActivityCompleted {}

        Set-Variable -Option Constant ProjectRoot ([String][IO.Path]::GetFullPath("$PSScriptRoot\..\.."))
        Set-Variable -Option Constant OutputPath ([String]"$TestDrive\build")
        Set-Variable -Option Constant OutputVmPath ([String]"$TestDrive\vm")

        Set-Variable -Option Constant ExpectedApps ([String[]]@(
                (Read-JsonFile "$ProjectRoot\src\3-configs\Windows\Tools\Debloat app list.json").AppId | ForEach-Object { $_.Split('#')[0].Trim() }
                'Microsoft.OneDrive'
            ))

        # The whole build, from the template and configs as they are in the repository: a template
        # regenerated with a newer unattend generator must still come out with every setting in place
        $Null = New-Item -ItemType Directory $OutputPath
        New-UnattendedFile $TestVersion $BuilderPath "$ProjectRoot\src" "$ProjectRoot\resources" "$ProjectRoot\templates" $OutputPath $OutputVmPath
    }

    It 'Should publish <FileName> with every setting filled in' -ForEach @(
        @{ FileName = 'autounattend-English.xml'; UiLanguage = 'en-US' }
        @{ FileName = 'autounattend-Russian.xml'; UiLanguage = 'ru-RU' }
    ) {
        Set-Variable -Option Constant Content ([String](Read-TextFile "$OutputPath\$FileName"))
        Set-Variable -Option Constant PackageList ([String][Regex]::Match($Content, 'RemovePackage\.ps1">\s*\$selectors = @\(([\s\S]*?)\);').Groups[1].Value)

        { Assert-UnattendedFile $FileName $Content } | Should -Not -Throw
        $Content | Should -Match "<!-- Version: $([Regex]::Escape($TestVersion)) -->"
        $Content | Should -Match "<UILanguage>$UiLanguage</UILanguage>"
        [Regex]::Matches($PackageList, "'((?:[^']|'')*)';") | ForEach-Object { $_.Groups[1].Value.Replace("''", "'") } | Should -Be $ExpectedApps
        $Content | Should -Match 'Set-MpPreference -'
        $Content | Should -Match 'powercfg /OverlaySetActive'
        $Content | Should -Match 'C:\\Windows\\Setup\\AppAssociations\.xml'
        foreach ($ClassId in @('86ca1aa0-34aa-4e8b-a509-50c905bae2a2', '51668040-5e31-4023-bbe3-149163bd80f1')) {
            # Once for the first sign-in, and once in each of the two copies of the personalization config
            [Regex]::Matches($Content, "reg\.exe add `"HKCU\\Software\\Classes\\CLSID\\{$ClassId}\\InprocServer32`" /ve /f;").Count | Should -Be 1
            [Regex]::Matches($Content, "\[HKEY_USERS\\DefaultUser\\Software\\Classes\\CLSID\\{$ClassId}\\InprocServer32\]", 'IgnoreCase').Count | Should -Be 2
        }
        $Content | Should -Not -Match 'C:\\Windows\\Setup\\Scripts\\'
    }

    It 'Should keep the development-only sections in the VM copy' {
        Set-Variable -Option Constant Content ([String](Read-TextFile "$OutputVmPath\unattend\autounattend.xml"))

        $Content | Should -Match '<AutoLogon>'
        $Content | Should -Match 'VBoxGuestAdditions\.ps1'
    }
}

# The part of the first sign-in script that downloads the app, run as the published file has it
Describe 'First sign-in download' {
    BeforeAll {
        Set-Variable -Option Constant Template ([String](Read-TextFile "$PSScriptRoot\..\..\templates\autounattend.xml"))
        Set-Variable -Option Constant FirstLogonScript ([String][Net.WebUtility]::HtmlDecode([Regex]::Match($Template, 'unattend-0a\.ps1">\n([\s\S]*?)\t\t</File>').Groups[1].Value))

        Set-Variable -Option Constant AppFile ([String]"$TestDrive\qiiwexc.bat")
        Set-Variable -Option Constant AppContent ([String]'TEST_APP')
        Set-Variable -Option Constant ReleasePage ([String]'https://github.com/qiiwexc/qiiwexc.github.io/releases/latest')

        # From the first line about the download: those before it change the registry and delete setup files
        [String]$DownloadScript = $FirstLogonScript.Substring($FirstLogonScript.IndexOf('Set-Variable -Option Constant BatchFileUrl'))
        foreach ($Replacement in @(
                @('$env:USERPROFILE\Desktop\qiiwexc.bat', $AppFile),
                @('$env:TEMP\qiiwexc-SHA256SUMS.txt', "$TestDrive\sums.txt"),
                @('[Void][Windows.Forms.MessageBox]::Show(', 'Show-TestMessage @(')
            )) {
            if (-not $DownloadScript.Contains($Replacement[0])) {
                throw "The first sign-in script no longer contains '$($Replacement[0])'"
            }
            $DownloadScript = $DownloadScript.Replace($Replacement[0], $Replacement[1])
        }
        Set-Variable -Option Constant Download ([ScriptBlock]::Create($DownloadScript))

        function Show-TestMessage {}

        Mock Add-Type {}
        Mock Start-Process {}
        Mock Show-TestMessage {}
        Mock Invoke-WebRequest { Set-Content -LiteralPath $OutFile $AppContent -NoNewline -Encoding Ascii } -ParameterFilter { $OutFile -eq $AppFile }
    }

    It 'Should start a download that matches its checksum' {
        Mock Invoke-WebRequest { Set-Content -LiteralPath $OutFile "$((Get-FileHash $AppFile -Algorithm SHA256).Hash.ToLower())  qiiwexc.bat" } -ParameterFilter { $Uri -like '*SHA256SUMS.txt' }

        & $Download

        Test-Path $AppFile | Should -BeTrue
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Start-Process -Exactly 1 -ParameterFilter { $FilePath -eq $AppFile }
        Should -Invoke Show-TestMessage -Exactly 0
    }

    It 'Should delete a download that fails its check, say so and open nothing, with <Name>' -ForEach @(
        @{ Name = 'another checksum'; Sums = "$('0' * 64)  qiiwexc.bat" }
        @{ Name = 'no checksum for it'; Sums = "$('0' * 64)  other.txt" }
    ) {
        Mock Invoke-WebRequest { Set-Content -LiteralPath $OutFile $Sums } -ParameterFilter { $Uri -like '*SHA256SUMS.txt' }

        & $Download

        Test-Path $AppFile | Should -BeFalse
        Should -Invoke Start-Process -Exactly 0
        Should -Invoke Show-TestMessage -Exactly 1
    }

    It 'Should open the release page when the download fails, and leave no unchecked file' {
        Mock Invoke-WebRequest { throw $TestException } -ParameterFilter { $Uri -like '*SHA256SUMS.txt' }

        & $Download

        Test-Path $AppFile | Should -BeFalse
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Start-Process -Exactly 1 -ParameterFilter { $FilePath -eq $ReleasePage }
        Should -Invoke Show-TestMessage -Exactly 0
    }

    # The generator's URL in the template's first comment is what the template is regenerated from
    It 'Should be the script that the generator URL reproduces' {
        Set-Variable -Option Constant UrlScript ([String][Net.WebUtility]::UrlDecode([Regex]::Match($Template, '&FirstLogonScript0=([^&]*)').Groups[1].Value))

        $UrlScript.Replace("`r`n", "`n").Trim() | Should -BeExactly $FirstLogonScript.Trim()
    }
}
