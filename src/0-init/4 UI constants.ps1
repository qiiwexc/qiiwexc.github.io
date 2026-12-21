# The text size of Windows' accessibility settings, 100% to 225%, as a factor. WPF scales with the display on its own, but
# not with this. Windows does not store it until it is changed
function Get-TextScale {
    try {
        Set-Variable -Option Constant Percentage ([Int](Get-ItemPropertyValue 'HKCU:\Software\Microsoft\Accessibility' -Name 'TextScaleFactor' -ErrorAction Stop))
    } catch {
        return [Double]1
    }

    return [Double]([Math]::Min([Math]::Max($Percentage, 100), 225) / 100)
}

Set-Variable -Option Constant TEXT_SCALE ([Double](Get-TextScale))

Set-Variable -Option Constant FONT_NAME ([String]'Segoe UI')
Set-Variable -Option Constant FONT_SIZE_LOG ([Double](11 * $TEXT_SCALE))
Set-Variable -Option Constant FONT_SIZE_NORMAL ([Double](12 * $TEXT_SCALE))
Set-Variable -Option Constant FONT_SIZE_BUTTON ([Double](14 * $TEXT_SCALE))
Set-Variable -Option Constant FONT_SIZE_HEADER ([Double](16 * $TEXT_SCALE))

# As wide as the text in them needs, so that larger text is not cut off
Set-Variable -Option Constant CARD_COLUMN_WIDTH ([Double](230 * $TEXT_SCALE))
Set-Variable -Option Constant FORM_MIN_WIDTH ([Int][Math]::Ceiling(725 * $TEXT_SCALE))

function Get-DllIcon {
    param(
        [Parameter(Position = 0, Mandatory)][Int]$ResourceId
    )

    # By resource ID, which ExtractIconEx takes as a negative index: an icon keeps its ID when Windows adds others,
    # while its position among them shifts from one version to the next
    $large = New-Object IntPtr[] 1
    $small = New-Object IntPtr[] 1
    [void][Qiiwexc.NativeMethods]::ExtractIconEx("$PATH_SYSTEM_32\imageres.dll", -$ResourceId, $large, $small, 1)
    if ($small[0] -ne [IntPtr]::Zero) { [void][Qiiwexc.NativeMethods]::DestroyIcon($small[0]) }

    # An icon missing from this version of Windows must not stop the window from opening
    if ($large[0] -eq [IntPtr]::Zero) {
        return [Drawing.Icon][Drawing.SystemIcons]::Application.Clone()
    }

    Set-Variable -Option Constant TempIcon ([Drawing.Icon][Drawing.Icon]::FromHandle($large[0]))
    Set-Variable -Option Constant Icon ([Drawing.Icon]$TempIcon.Clone())
    $TempIcon.Dispose()
    [void][Qiiwexc.NativeMethods]::DestroyIcon($large[0])
    return $Icon
}

# A cube, and two circling arrows while an operation runs
Set-Variable -Option Constant ICON_DEFAULT ([Drawing.Icon](Get-DllIcon 198))
Set-Variable -Option Constant ICON_WORKING ([Drawing.Icon](Get-DllIcon 1401))
