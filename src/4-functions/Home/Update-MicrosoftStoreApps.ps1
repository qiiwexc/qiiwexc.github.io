function Update-MicrosoftStoreApps {
    try {
        Write-LogInfo 'Starting Microsoft Store apps update...'

        if (Test-WindowsDebloatIsRunning) {
            Write-LogWarning 'Windows debloat utility is currently running, which may interfere with the Microsoft Store apps update process'
            Write-LogWarning 'Repeat the attempt after the debloat utility has finished running'
            return
        }

        Set-Variable -Option Constant AppManagement ([CimInstance](Get-CimInstance MDM_EnterpriseModernAppManagement_AppManagement01 -Namespace 'root\cimv2\mdm\dmmap' -ErrorAction Stop))
        if (-not $AppManagement) {
            throw 'Windows returned nothing to start the update with'
        }

        Set-Variable -Option Constant ReturnValue ([Int](Invoke-CimMethod -InputObject $AppManagement -MethodName 'UpdateScanMethod' -ErrorAction Stop).ReturnValue)
        if ($ReturnValue -ne 0) {
            throw "Windows refused to start the update (code $ReturnValue)"
        }

        Out-Success
    } catch {
        Out-Failure "Failed to update Microsoft Store apps: $_"
    }
}
