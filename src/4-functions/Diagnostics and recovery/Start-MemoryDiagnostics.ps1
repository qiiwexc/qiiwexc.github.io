function Start-MemoryDiagnostics {
    try {
        Write-LogInfo 'Starting Windows Memory Diagnostic...'

        Start-Process "$PATH_SYSTEM_32\mdsched.exe" -ErrorAction Stop

        Out-Success
    } catch {
        Out-Failure "Failed to start Windows Memory Diagnostic: $_"
    }
}
