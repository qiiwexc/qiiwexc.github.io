function Start-Defragmentation {
    try {
        Write-LogInfo 'Starting Optimize Drives...'

        Start-Process "$PATH_SYSTEM_32\dfrgui.exe" -ErrorAction Stop

        Out-Success
    } catch {
        Out-Failure "Failed to start Optimize Drives: $_"
    }
}
