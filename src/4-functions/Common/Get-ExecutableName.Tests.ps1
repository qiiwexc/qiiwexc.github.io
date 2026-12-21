BeforeAll {
    . $PSCommandPath.Replace('.Tests.ps1', '.ps1')
}

Describe 'Get-ExecutableName' {
    It 'Should return default executable name for unknown zip file' {
        Get-ExecutableName 'SomeApp.zip' 'SomeApp' | Should -BeExactly 'SomeApp.exe'
    }

    It 'Should return Office Installer executable' {
        Get-ExecutableName 'Office_Installer.zip' 'Office_Installer' | Should -BeExactly 'Office Installer.exe'
    }

    It 'Should return 64-bit CPU-Z executable' {
        Get-ExecutableName 'cpu-z_1.2.3.zip' 'cpu-z_1.2.3' | Should -BeExactly 'cpu-z_1.2.3\cpuz_x64.exe'
    }

    It 'Should return SDI_auto executable' {
        Get-ExecutableName 'sdi.zip' 'sdi' | Should -BeExactly 'sdi\SDI_auto.bat'
    }

    It 'Should return Ventoy2Disk executable' {
        Get-ExecutableName 'ventoy_1.2.3.zip' 'ventoy_1.2.3' | Should -BeExactly 'ventoy_1.2.3\ventoy_1.2.3\Ventoy2Disk.exe'
    }

    It 'Should return Victoria executable' {
        Get-ExecutableName 'Victoria_1.2.3.zip' 'Victoria_1.2.3' | Should -BeExactly 'Victoria_1.2.3\Victoria_1.2.3\Victoria.exe'
    }
}
