function Set-StrictSecurityConfiguration {
    Write-LogWarning 'Strict security settings may stop old programs, HTML applications (.hta), and programs that use certificate keys in the background from working'

    [Collections.Generic.List[String]]$ConfigLines = Add-SysPrepConfig $CONFIG_SECURITY_STRICT

    try {
        Import-RegistryConfiguration 'Windows Strict Security Config' $ConfigLines -ErrorAction Stop
        Out-Success
    } catch {
        Out-Failure "Failed to apply Windows strict security configuration: $_"
    }
}
