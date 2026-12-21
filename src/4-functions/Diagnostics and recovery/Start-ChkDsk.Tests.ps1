BeforeAll {
    # Untyped stubs so Pester can mock Windows-only commands on any host —
    # mocks and ParameterFilters bind against these simple parameters on every platform
    function chkdsk { }

    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\..\Common\types.ps1"
    . "$PSScriptRoot\..\App lifecycle\Initialize-AppDirectory.ps1"
    . "$PSScriptRoot\..\App lifecycle\Logger.ps1"
    . "$PSScriptRoot\..\App lifecycle\Progressbar.ps1"
    . "$PSScriptRoot\Get-ChkDskYesKey.ps1"
    . "$PSScriptRoot\Test-ChkDskIsScheduled.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant PATH_APP_DIR ([String]'TestDrive:\AppDir')
    Set-Variable -Option Constant PATH_SYSTEM_32 ([String]'TEST_PATH_SYSTEM_32')

    Set-Variable -Option Constant TestLogPath ([String]"$PATH_APP_DIR\chkdsk.log")
}

Describe 'Start-ChkDsk' {
    BeforeAll {
        Mock Write-LogInfo {}
        Mock Write-LogWarning {}
        Mock Initialize-AppDirectory {}
        Mock New-Activity {}
        Mock Write-ActivityProgress {}
        Mock Write-ActivityCompleted {}
        Mock chkdsk { return @('The type of the file system is NTFS.') }
        Mock Set-Content {}
        Mock Start-Process { return [PSCustomObject]@{ ExitCode = 3 } }
        Mock Out-Success {}
        Mock Out-Failure {}
        # Not Y, so that only an answer in the display language passes
        Mock Get-ChkDskYesKey { return 'J' }
        Mock Test-ChkDskIsScheduled { return $True }
    }

    BeforeEach {
        $script:OS_VERSION = 10
        $global:LASTEXITCODE = 0
    }

    It 'Should run immediate scan, write filtered log and open Notepad' {
        Start-ChkDsk

        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke New-Activity -Exactly 1
        Should -Invoke chkdsk -Exactly 1
        Should -Invoke chkdsk -Exactly 1 -ParameterFilter { $args[0] -eq $env:SystemDrive -and $args -contains '/scan' -and $args -contains '/perf' }
        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Set-Content -Exactly 1 -ParameterFilter { $Path -eq $TestLogPath }
        Should -Invoke Write-ActivityCompleted -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Start-Process -Exactly 1 -ParameterFilter {
            $FilePath -eq "$PATH_SYSTEM_32\notepad.exe" -and
            $ArgumentList -eq $TestLogPath
        }
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should filter out progress lines and update progress bar from total percentage' {
        Mock chkdsk {
            return @(
                'The type of the file system is NTFS.',
                'Progress: 0 of 2264064 done; Stage:  0%; Total:  0%; ETA:   1:48:50    ',
                'Progress: 500000 of 2264064 done; Stage: 22%; Total: 50%; ETA:   0:01:00    ',
                '2264064 file records processed.',
                'Progress: 2264064 of 2264064 done; Stage: 100%; Total: 99%; ETA:   0:00:01    ',
                'Windows has scanned the file system and found no problems.'
            )
        }

        Start-ChkDsk

        Should -Invoke Write-ActivityProgress -Exactly 1 -ParameterFilter { $PercentComplete -eq 0 }
        Should -Invoke Write-ActivityProgress -Exactly 1 -ParameterFilter { $PercentComplete -eq 50 }
        Should -Invoke Write-ActivityProgress -Exactly 1 -ParameterFilter { $PercentComplete -eq 99 }

        Should -Invoke Set-Content -Exactly 1 -ParameterFilter {
            $Value -notmatch '\d+\s*%.*\d+\s*%' -and
            $Value -match 'The type of the file system is NTFS\.' -and
            $Value -match '2264064 file records processed\.'
        }
    }

    It 'Should handle non-English chkdsk progress output' {
        Mock chkdsk {
            return @(
                'Тип файловой системы: NTFS.',
                'Выполнено: 0 из 2264064; Этап:  0%; Всего:  0%; Осталось:   1:48:50    ',
                'Выполнено: 500000 из 2264064; Этап: 22%; Всего: 50%; Осталось:   0:01:00    ',
                '2264064 записей файлов обработано.',
                'Windows проверила файловую систему и не нашла проблем.'
            )
        }

        Start-ChkDsk

        Should -Invoke Write-ActivityProgress -Exactly 1 -ParameterFilter { $PercentComplete -eq 0 }
        Should -Invoke Write-ActivityProgress -Exactly 1 -ParameterFilter { $PercentComplete -eq 50 }
        Should -Invoke Set-Content -Exactly 1 -ParameterFilter {
            $Value -notmatch '\d+\s*%.*\d+\s*%' -and
            $Value -match 'Тип файловой системы: NTFS\.' -and
            $Value -match '2264064 записей файлов обработано\.' -and
            $Value -match 'Windows проверила файловую систему'
        }
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should warn when the scan reports problems' {
        Mock chkdsk { $global:LASTEXITCODE = 1; return @('Windows has found problems that must be fixed offline.') }

        Start-ChkDsk

        Should -Invoke Set-Content -Exactly 1
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 1 -ParameterFilter { $Message -like '*exit code 1*' }
        Should -Invoke Write-ActivityCompleted -Exactly 1
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should schedule full scan via cmd, answering in the display language, when ScheduleFullScan is specified' {
        Start-ChkDsk -ScheduleFullScan

        Should -Invoke Initialize-AppDirectory -Exactly 0
        Should -Invoke New-Activity -Exactly 0
        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Start-Process -Exactly 1 -ParameterFilter {
            $FilePath -eq "$PATH_SYSTEM_32\cmd.exe" -and
            $ArgumentList -eq "/c `"echo J| `"$PATH_SYSTEM_32\chkdsk.exe`" %SystemDrive% /f /r`"" -and
            $NoNewWindow -eq $True -and
            $Wait -eq $True
        }
        Should -Invoke Write-LogWarning -Exactly 1
        Should -Invoke Out-Success -Exactly 1
        Should -Invoke Out-Failure -Exactly 0
    }

    It 'Should not report a full scan as scheduled when Windows has none scheduled' {
        Mock Test-ChkDskIsScheduled { return $False }

        Start-ChkDsk -ScheduleFullScan

        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
        Should -Invoke Out-Failure -Exactly 1 -ParameterFilter { $Message -like '*did not schedule the scan*exit code 3*' }
    }

    It 'Should handle chkdsk failure during immediate scan' {
        Mock chkdsk { throw $TestException }

        Start-ChkDsk

        Should -Invoke New-Activity -Exactly 1
        Should -Invoke Write-ActivityCompleted -Exactly 0
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }

    It 'Should handle Start-Process failure when scheduling full scan' {
        Mock Start-Process { throw $TestException }

        Start-ChkDsk -ScheduleFullScan

        Should -Invoke Start-Process -Exactly 1
        Should -Invoke Out-Success -Exactly 0
        Should -Invoke Out-Failure -Exactly 1
    }

    It 'Should use OEM code page on Windows 10' {
        $script:OS_VERSION = 10
        Mock chkdsk {
            $global:TestCapturedCodePage = [Console]::OutputEncoding.CodePage
            return @('test')
        }

        Start-ChkDsk

        $global:TestCapturedCodePage | Should -Be ([System.Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
        Remove-Variable TestCapturedCodePage -Scope Global
    }

    It 'Should use ANSI code page on Windows 11' {
        $script:OS_VERSION = 11
        Mock chkdsk {
            $global:TestCapturedCodePage = [Console]::OutputEncoding.CodePage
            return @('test')
        }

        Start-ChkDsk

        $global:TestCapturedCodePage | Should -Be ([System.Globalization.CultureInfo]::CurrentCulture.TextInfo.ANSICodePage)
        Remove-Variable TestCapturedCodePage -Scope Global
    }

    It 'Should restore console encoding after scan' {
        $OriginalEncoding = [Console]::OutputEncoding

        Start-ChkDsk

        [Console]::OutputEncoding | Should -Be $OriginalEncoding
    }

    It 'Should restore console encoding after scan failure' {
        $OriginalEncoding = [Console]::OutputEncoding
        Mock chkdsk { throw $TestException }

        Start-ChkDsk

        [Console]::OutputEncoding | Should -Be $OriginalEncoding
    }
}
