function Update-Windows {
    try {
        Write-LogInfo 'Starting Windows Update...'

        Start-Process "$PATH_SYSTEM_32\UsoClient.exe" 'StartInteractiveScan' -ErrorAction Stop

        Out-Success
    } catch {
        Out-Failure "Failed to update Windows: $_"
    }
}
