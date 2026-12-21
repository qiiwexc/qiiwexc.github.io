function Get-BatteryReport {
    try {
        Write-LogInfo 'Exporting battery report...'

        Set-Variable -Option Constant ReportPath ([String]"$PATH_REPORT_DIR\battery_report.html")

        New-Directory $PATH_REPORT_DIR

        powercfg /BatteryReport /Output $ReportPath

        if ($LASTEXITCODE -ne 0) {
            throw "powercfg exited with code $LASTEXITCODE"
        }

        Open-InBrowser $ReportPath

        Out-Success
    } catch {
        Out-Failure "Failed to export battery report: $_"
    }
}
