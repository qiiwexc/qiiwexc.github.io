BeforeAll {
    # Define untyped stubs before BitsTransfer module auto-loads,
    # so Pester mocks use simple parameters instead of the module's typed [BitsJob[]] constraint
    # (this also lets the suite run on hosts without the BitsTransfer module)
    function Start-BitsTransfer { [CmdletBinding()] param([String]$Source, [String]$Destination, [Switch]$Asynchronous) }
    function Complete-BitsTransfer { param($BitsJob) }
    function Remove-BitsTransfer { param($BitsJob) }

    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')

    . "$PSScriptRoot\Move-OutOfAppDirectory.ps1"
    . "$PSScriptRoot\Network.ps1"
    . "$PSScriptRoot\..\App lifecycle\Initialize-AppDirectory.ps1"
    . "$PSScriptRoot\..\App lifecycle\Logger.ps1"
    . "$PSScriptRoot\..\App lifecycle\Progressbar.ps1"

    Set-Variable -Option Constant TestException ([String]'TEST_EXCEPTION')

    Set-Variable -Option Constant PATH_APP_DIR ([String]'TEST_TEMP_DIR')
    Set-Variable -Option Constant PATH_WORKING_DIR ([String]'TEST_TEMP_DIR')

    Set-Variable -Option Constant TestUrlLeaf ([String]'TEST_URL_LEAF')
    Set-Variable -Option Constant TestUrl ([String]"TEST_URL_PARENT/$TestUrlLeaf")
    Set-Variable -Option Constant TestSaveAs ([String]'TEST_SAVE_AS')

    Set-Variable -Option Constant TestTempPath ([String]"$PATH_APP_DIR\$TestUrlLeaf")
    Set-Variable -Option Constant TestTempPathSaveAs ([String]"$PATH_APP_DIR\$TestSaveAs")

    Set-Variable -Option Constant TestSavePath ([String]"$PATH_WORKING_DIR\$TestUrlLeaf")
    Set-Variable -Option Constant TestSavePathSaveAs ([String]"$PATH_WORKING_DIR\$TestSaveAs")

    Set-Variable -Option Constant TestSigner ([String]'TEST_SIGNER')

    # What Get-AuthenticodeSignature returns, as far as the check reads it: an unsigned file has no certificate
    function New-TestSignature([String]$Status, [String]$Signer) {
        $Certificate = $Null
        if ($Signer) {
            $Certificate = [PSCustomObject]@{ Name = $Signer } | Add-Member -MemberType ScriptMethod -Name GetNameInfo -Value { $this.Name } -PassThru
        }
        return [PSCustomObject]@{ Status = $Status; SignerCertificate = $Certificate }
    }
}

Describe 'Start-Download' {
    BeforeAll {
        Mock Write-ActivityProgress {}
        Mock Test-Path {
            $script:TestPathCalls++
            return $script:TestPathCalls -ge $FileAppearsAtCall
        }
        Mock Write-LogWarning {}
        Mock Test-NetworkConnection { return $True }
        Mock Initialize-AppDirectory {}
        Mock Start-BitsTransfer { return [PSCustomObject]@{ JobState = 'Transferred'; BytesTotal = 0; BytesTransferred = 0; ErrorDescription = '' } }
        Mock Complete-BitsTransfer {}
        Mock Get-Item { return [PSCustomObject]@{ Length = 1024 } }
        Mock Invoke-WebRequest {}
        Mock Remove-BitsTransfer {}
        Mock Remove-Item {}
        Mock Start-Sleep {}
        Mock Move-OutOfAppDirectory {}
        Mock Out-Success {}
        Mock Get-AuthenticodeSignature { return New-TestSignature 'Valid' $TestSigner }
    }

    BeforeEach {
        # State for the Test-Path mock above: it returns False until call N, then True from call N onward.
        # Set FileAppearsAtCall=2 for download tests (call 1 = not cached, call 2+ = file exists).
        # Default (1) means file exists immediately (already downloaded scenario).
        [Int]$script:TestPathCalls = 0
        [Int]$FileAppearsAtCall = 1
    }

    It 'Should download file' {
        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Test-Path -Exactly 3
        Should -Invoke Test-Path -Exactly 3 -ParameterFilter { $LiteralPath -eq $TestSavePath }
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 1 -ParameterFilter {
            $Source -eq $TestUrl -and
            $Destination -eq $TestTempPath -and
            $Asynchronous -eq $True
        }
        Should -Invoke Complete-BitsTransfer -Exactly 1
        Should -Invoke Get-Item -Exactly 2
        Should -Invoke Invoke-WebRequest -Exactly 0
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 1 -ParameterFilter {
            $Path -eq $TestTempPath -and
            $Destination -eq $TestSavePath
        }
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should download file with custom save path' {
        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl $TestSaveAs | Should -BeExactly $TestSavePathSaveAs

        Should -Invoke Test-Path -Exactly 3
        Should -Invoke Test-Path -Exactly 3 -ParameterFilter { $LiteralPath -eq $TestSavePathSaveAs }
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 1 -ParameterFilter {
            $Source -eq $TestUrl -and
            $Destination -eq $TestTempPathSaveAs -and
            $Asynchronous -eq $True
        }
        Should -Invoke Complete-BitsTransfer -Exactly 1
        Should -Invoke Get-Item -Exactly 2
        Should -Invoke Invoke-WebRequest -Exactly 0
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 1 -ParameterFilter {
            $Path -eq $TestTempPathSaveAs -and
            $Destination -eq $TestSavePathSaveAs
        }
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should download file to temporary path' {
        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl -Temp | Should -BeExactly $TestSavePath

        Should -Invoke Test-Path -Exactly 3
        Should -Invoke Test-Path -Exactly 3 -ParameterFilter { $LiteralPath -eq $TestTempPath }
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Complete-BitsTransfer -Exactly 1
        Should -Invoke Get-Item -Exactly 2
        Should -Invoke Invoke-WebRequest -Exactly 0
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should return existing file if already downloaded' {
        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Test-Path -Exactly 1 -ParameterFilter { $LiteralPath -eq $TestTempPath }
        Should -Invoke Write-LogWarning -Exactly 1
        Should -Invoke Test-NetworkConnection -Exactly 0
        Should -Invoke Initialize-AppDirectory -Exactly 0
        Should -Invoke Start-BitsTransfer -Exactly 0
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should throw if no network connection' {
        Mock Test-NetworkConnection { return $False }

        [Int]$FileAppearsAtCall = 2

        { Start-Download $TestUrl } | Should -Throw 'No network connection detected'

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 0
        Should -Invoke Start-BitsTransfer -Exactly 0
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should throw if download fails' {
        # Test-Path sequence: False (not cached), then for each attempt True (BITS file exists), False (final validation fails)
        [Bool[]]$script:PathResults = @($False, $True, $False, $True, $False, $True, $False)
        [Int]$script:TestPathCalls = 0
        Mock Test-Path {
            $script:TestPathCalls++
            return $script:PathResults[$script:TestPathCalls - 1]
        }

        { Start-Download $TestUrl } | Should -Throw 'Download failed after 3 attempts: Possibly computer is offline or disk is full'

        Should -Invoke Test-Path -Exactly 7
        Should -Invoke Write-LogWarning -Exactly 4
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 3
        Should -Invoke Complete-BitsTransfer -Exactly 3
        Should -Invoke Start-Sleep -Exactly 2
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Test-Path failure' {
        Mock Test-Path { throw $TestException }

        { Start-Download $TestUrl } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Test-NetworkConnection -Exactly 0
        Should -Invoke Initialize-AppDirectory -Exactly 0
        Should -Invoke Start-BitsTransfer -Exactly 0
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Test-NetworkConnection failure' {
        Mock Test-NetworkConnection { throw $TestException }

        [Int]$FileAppearsAtCall = 2

        { Start-Download $TestUrl } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 0
        Should -Invoke Start-BitsTransfer -Exactly 0
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Initialize-AppDirectory failure' {
        Mock Initialize-AppDirectory { throw $TestException }

        [Int]$FileAppearsAtCall = 2

        { Start-Download $TestUrl } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 0
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should retry download on failure' {
        [Int]$script:WebRequestAttempts = 0
        Mock Invoke-WebRequest {
            $script:WebRequestAttempts++
            if ($script:WebRequestAttempts -lt 2) {
                throw 'Transient error'
            }
        }

        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl -NoBits | Should -BeExactly $TestSavePath

        Should -Invoke Test-Path -Exactly 2
        Should -Invoke Write-LogWarning -Exactly 2
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 2
        Should -Invoke Get-Item -Exactly 1
        Should -Invoke Start-Sleep -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should download with a web request when BITS cannot start' {
        Mock Start-BitsTransfer { throw $TestException }

        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Test-Path -Exactly 2
        Should -Invoke Write-LogWarning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 1 -ParameterFilter { $Message -like "BITS transfer failed, downloading with a web request instead: *$TestException*" }
        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Remove-BitsTransfer -Exactly 0
        Should -Invoke Invoke-WebRequest -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 1 -ParameterFilter {
            $Uri -eq $TestUrl -and
            $OutFile -eq $TestTempPath
        }
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should not go back to BITS once it has failed' {
        Mock Start-BitsTransfer { throw $TestException }
        [Int]$script:WebRequestAttempts = 0
        Mock Invoke-WebRequest {
            $script:WebRequestAttempts++
            if ($script:WebRequestAttempts -lt 2) {
                throw 'Transient error'
            }
        }

        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 2
        Should -Invoke Start-Sleep -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should handle a failure of both BITS and the web request' {
        Mock Start-BitsTransfer { throw $TestException }
        Mock Invoke-WebRequest { throw $TestException }

        [Int]$FileAppearsAtCall = 2

        { Start-Download $TestUrl } | Should -Throw 'Download failed after 3 attempts*'

        Should -Invoke Test-Path -Exactly 1
        # The switch to a web request, then each failed attempt but the last and each retry
        Should -Invoke Write-LogWarning -Exactly 5
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 3
        Should -Invoke Start-Sleep -Exactly 2
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should handle Move-OutOfAppDirectory failure' {
        Mock Move-OutOfAppDirectory { throw $TestException }

        [Int]$FileAppearsAtCall = 2

        { Start-Download $TestUrl } | Should -Throw $TestException

        Should -Invoke Test-Path -Exactly 3
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Complete-BitsTransfer -Exactly 1
        Should -Invoke Get-Item -Exactly 2
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should fallback to WebRequest when BITS returns empty file' {
        [Int]$FileAppearsAtCall = 2
        Mock Get-Item { return [PSCustomObject]@{ Length = 0 } }

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Complete-BitsTransfer -Exactly 1
        Should -Invoke Get-Item -Exactly 2
        Should -Invoke Remove-Item -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 1 -ParameterFilter {
            $Uri -eq $TestUrl -and
            $OutFile -eq $TestTempPath -and
            $UseBasicParsing -eq $True -and
            $TimeoutSec -gt 0
        }
        Should -Invoke Write-LogWarning -Exactly 2
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should download file using WebRequest when NoBits is specified' {
        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl -NoBits | Should -BeExactly $TestSavePath

        Should -Invoke Test-Path -Exactly 2
        Should -Invoke Write-LogWarning -Exactly 0
        Should -Invoke Test-NetworkConnection -Exactly 1
        Should -Invoke Initialize-AppDirectory -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 0
        Should -Invoke Complete-BitsTransfer -Exactly 0
        Should -Invoke Get-Item -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 1 -ParameterFilter {
            $Uri -eq $TestUrl -and
            $OutFile -eq $TestTempPath -and
            $UseBasicParsing -eq $True -and
            $TimeoutSec -gt 0
        }
        Should -Invoke Start-Sleep -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should remove a BITS job that ends in <State> and download with a web request instead' -ForEach @(
        @{ State = 'Error' }
        @{ State = 'TransientError' }
        @{ State = 'Suspended' }
    ) {
        Mock Start-BitsTransfer { return [PSCustomObject]@{ JobState = $State; BytesTotal = 0; BytesTransferred = 0; ErrorDescription = 'Transfer failed' } }

        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Complete-BitsTransfer -Exactly 0
        Should -Invoke Remove-BitsTransfer -Exactly 1
        # The partial download, which the job leaves in place of the file
        Should -Invoke Remove-Item -Exactly 1
        Should -Invoke Remove-Item -Exactly 1 -ParameterFilter { $LiteralPath -eq $TestTempPath }
        Should -Invoke Write-LogWarning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 1 -ParameterFilter { $Message -like "*BITS transfer error ($State): Transfer failed*" }
        Should -Invoke Invoke-WebRequest -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should remove the BITS job when completing it fails' {
        Mock Complete-BitsTransfer { throw $TestException }

        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Complete-BitsTransfer -Exactly 1
        Should -Invoke Remove-BitsTransfer -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    # Cancelling the operation stops it wherever it is, which for a download is most likely the wait for the job
    It 'Should remove the BITS job when the wait for it is interrupted' {
        Mock Start-BitsTransfer { return [PSCustomObject]@{ JobState = 'Transferring'; BytesTotal = 0; BytesTransferred = 0; ErrorDescription = '' } }
        Mock Start-Sleep { throw $TestException } -ParameterFilter { $Milliseconds -eq 200 }

        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Complete-BitsTransfer -Exactly 0
        Should -Invoke Remove-BitsTransfer -Exactly 1
        Should -Invoke Invoke-WebRequest -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should not remove a BITS job that completed' {
        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Complete-BitsTransfer -Exactly 1
        Should -Invoke Remove-BitsTransfer -Exactly 0
        Should -Invoke Remove-Item -Exactly 0
    }

    It 'Should track progress during BITS transfer' {
        $script:MockBitsJob = [PSCustomObject]@{
            JobState         = 'Transferring'
            BytesTotal       = 100
            BytesTransferred = 50
            ErrorDescription = ''
        }
        Mock Start-BitsTransfer { return $script:MockBitsJob }
        Mock Start-Sleep {
            # After first sleep tick, mark transfer as complete
            $script:MockBitsJob.JobState = 'Transferred'
            $script:MockBitsJob.BytesTransferred = 100
        } -ParameterFilter { $Milliseconds -eq 200 }

        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Complete-BitsTransfer -Exactly 1
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should verify checksum when Sha256 is provided' {
        [Int]$FileAppearsAtCall = 2
        Mock Get-FileHash { return [PSCustomObject]@{ Hash = 'ABC123' } }

        Start-Download $TestUrl -Sha256 'abc123' | Should -BeExactly $TestSavePath

        Should -Invoke Get-FileHash -Exactly 1
        Should -Invoke Get-FileHash -Exactly 1 -ParameterFilter {
            $LiteralPath -eq $TestSavePath -and
            $Algorithm -eq 'SHA256'
        }
        Should -Invoke Remove-Item -Exactly 0
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should throw and delete the file on checksum mismatch' {
        [Int]$FileAppearsAtCall = 2
        Mock Get-FileHash { return [PSCustomObject]@{ Hash = 'SOMETHING_ELSE' } }

        { Start-Download $TestUrl -Sha256 'abc123' } | Should -Throw '*Checksum mismatch*'

        # Each attempt's file
        Should -Invoke Start-BitsTransfer -Exactly 3
        Should -Invoke Get-FileHash -Exactly 3
        Should -Invoke Remove-Item -Exactly 3
        Should -Invoke Remove-Item -Exactly 3 -ParameterFilter { $LiteralPath -eq $TestSavePath }
        # Nothing unchecked reaches the user's folder
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should download again a file that arrived damaged' {
        [Int]$FileAppearsAtCall = 2
        [Int]$script:HashCalls = 0
        Mock Get-FileHash {
            $script:HashCalls++
            return [PSCustomObject]@{ Hash = $(if ($script:HashCalls -eq 1) { 'DAMAGED' } else { 'ABC123' }) }
        }

        Start-Download $TestUrl -Sha256 'abc123' | Should -BeExactly $TestSavePath

        Should -Invoke Start-BitsTransfer -Exactly 2
        Should -Invoke Remove-Item -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 1 -ParameterFilter { $Message -like 'Download attempt 1 failed: Checksum mismatch*' }
        Should -Invoke Move-OutOfAppDirectory -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should verify checksum of a previously downloaded file' {
        Mock Get-FileHash { return [PSCustomObject]@{ Hash = 'ABC123' } }

        Start-Download $TestUrl -Sha256 'abc123' | Should -BeExactly $TestSavePath

        Should -Invoke Get-FileHash -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 0
        Should -Invoke Write-LogWarning -Exactly 1
    }

    It 'Should download again when a previous download no longer matches the checksum' {
        [Int]$script:HashCalls = 0
        Mock Get-FileHash {
            $script:HashCalls++
            return [PSCustomObject]@{ Hash = $(if ($script:HashCalls -eq 1) { 'PREVIOUS_VERSION' } else { 'ABC123' }) }
        }

        Start-Download $TestUrl -Sha256 'abc123' | Should -BeExactly $TestSavePath

        Should -Invoke Get-FileHash -Exactly 2
        Should -Invoke Remove-Item -Exactly 1 -ParameterFilter { $LiteralPath -eq $TestSavePath }
        Should -Invoke Write-LogWarning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 1 -ParameterFilter { $Message -like '*does not pass verification*' }
        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should not check a signature when no signer is given' {
        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl | Should -BeExactly $TestSavePath

        Should -Invoke Get-AuthenticodeSignature -Exactly 0
    }

    It 'Should verify the signature when Signer is provided' {
        [Int]$FileAppearsAtCall = 2

        Start-Download $TestUrl -Signer $TestSigner | Should -BeExactly $TestSavePath

        Should -Invoke Get-AuthenticodeSignature -Exactly 1
        Should -Invoke Get-AuthenticodeSignature -Exactly 1 -ParameterFilter { $LiteralPath -eq $TestSavePath }
        Should -Invoke Remove-Item -Exactly 0
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should verify both the checksum and the signature when both are given' {
        [Int]$FileAppearsAtCall = 2
        Mock Get-FileHash { return [PSCustomObject]@{ Hash = 'ABC123' } }

        Start-Download $TestUrl -Sha256 'abc123' -Signer $TestSigner | Should -BeExactly $TestSavePath

        Should -Invoke Get-FileHash -Exactly 1
        Should -Invoke Get-AuthenticodeSignature -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    # Named apart from the function's own $Signer, which the mock would otherwise see instead
    It 'Should throw and delete the file when the signature is <Case>' -ForEach @(
        @{ Case = 'from another signer'; CaseStatus = 'Valid'; CaseSigner = 'SOMEONE_ELSE' }
        @{ Case = 'not valid'; CaseStatus = 'HashMismatch'; CaseSigner = 'TEST_SIGNER' }
        @{ Case = 'missing'; CaseStatus = 'NotSigned'; CaseSigner = '' }
    ) {
        [Int]$FileAppearsAtCall = 2
        Mock Get-AuthenticodeSignature { return New-TestSignature $CaseStatus $CaseSigner }

        { Start-Download $TestUrl -Signer $TestSigner } | Should -Throw "*Signature check failed*got status '$CaseStatus' from '$CaseSigner'*"

        Should -Invoke Get-AuthenticodeSignature -Exactly 3
        Should -Invoke Remove-Item -Exactly 3
        Should -Invoke Remove-Item -Exactly 3 -ParameterFilter { $LiteralPath -eq $TestSavePath }
        Should -Invoke Out-Success -Exactly 0
    }

    It 'Should verify the signature of a previously downloaded file' {
        Start-Download $TestUrl -Signer $TestSigner | Should -BeExactly $TestSavePath

        Should -Invoke Get-AuthenticodeSignature -Exactly 1
        Should -Invoke Start-BitsTransfer -Exactly 0
        Should -Invoke Write-LogWarning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 1 -ParameterFilter { $Message -like '*Previous download found*' }
    }

    It 'Should download again when a previous download does not pass the signature check' {
        [Int]$script:SignatureCalls = 0
        Mock Get-AuthenticodeSignature {
            $script:SignatureCalls++
            return New-TestSignature $(if ($script:SignatureCalls -eq 1) { 'NotSigned' } else { 'Valid' }) $TestSigner
        }

        Start-Download $TestUrl -Signer $TestSigner | Should -BeExactly $TestSavePath

        Should -Invoke Get-AuthenticodeSignature -Exactly 2
        Should -Invoke Remove-Item -Exactly 1 -ParameterFilter { $LiteralPath -eq $TestSavePath }
        Should -Invoke Write-LogWarning -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 1 -ParameterFilter { $Message -like '*does not pass verification*' }
        Should -Invoke Start-BitsTransfer -Exactly 1
        Should -Invoke Out-Success -Exactly 1
    }

    It 'Should handle Invoke-WebRequest failure when NoBits is specified' {
        Mock Invoke-WebRequest { throw $TestException }

        [Int]$FileAppearsAtCall = 2

        { Start-Download $TestUrl -NoBits } | Should -Throw 'Download failed after 3 attempts*'

        Should -Invoke Invoke-WebRequest -Exactly 3
        Should -Invoke Start-BitsTransfer -Exactly 0
        Should -Invoke Move-OutOfAppDirectory -Exactly 0
        Should -Invoke Out-Success -Exactly 0
    }
}

Describe 'Start-Download to a folder with square brackets in its name' {
    BeforeAll {
        Mock Write-ActivityProgress {}
        Mock Write-LogWarning {}
        Mock Test-NetworkConnection { return $True }
        Mock Initialize-AppDirectory {}
        Mock Out-Success {}
        Mock Start-Sleep {}
        # As long as a file has to be not to be called small
        Mock Invoke-WebRequest { [IO.File]::WriteAllText($OutFile, 'A' * 1KB) }

        Set-Variable -Option Constant TestHash ([String]'6ab72eeb9e77b07540897e0c8d6d23ec8eef0f8c3a47e1b3f4e93443d9536bed')
        Set-Variable -Option Constant TestRoot ([String](Get-Item 'TestDrive:\').FullName.TrimEnd('\'))
    }

    BeforeEach {
        [String]$PATH_APP_DIR = "$TestRoot\app"
        [String]$PATH_WORKING_DIR = "$TestRoot\Tools [usb]"
        foreach ($Folder in $PATH_APP_DIR, $PATH_WORKING_DIR) {
            if ([IO.Directory]::Exists($Folder)) {
                [IO.Directory]::Delete($Folder, $True)
            }
            [Void][IO.Directory]::CreateDirectory($Folder)
        }
        Set-Variable -Option Constant TestFile ([String]"$PATH_WORKING_DIR\$TestUrlLeaf")
    }

    It 'Should save the file there, and find it again' {
        Start-Download $TestUrl -Sha256 $TestHash -NoBits | Should -BeExactly $TestFile
        [IO.File]::Exists($TestFile) | Should -BeTrue

        Start-Download $TestUrl -Sha256 $TestHash -NoBits | Should -BeExactly $TestFile

        Should -Invoke Invoke-WebRequest -Exactly 1
        Should -Invoke Write-LogWarning -Exactly 1 -ParameterFilter { $Message -like '*Previous download found*' }
    }

    It 'Should replace a file of an earlier version there' {
        [IO.File]::WriteAllText($TestFile, 'EARLIER_VERSION')

        Start-Download $TestUrl -Sha256 $TestHash -NoBits | Should -BeExactly $TestFile

        [IO.File]::ReadAllText($TestFile) | Should -BeExactly ('A' * 1KB)
    }
}
