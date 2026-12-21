#Requires -Version 5

# Opens the app's real window from its source, through the real entry point, goes through its tabs, clicks a button whose
# handler fails, and closes it, then writes what it saw to a JSON file. The window is transparent and takes no focus, and
# nothing outside it is touched. Run it in a fresh STA process, which the caller ends if it hangs:
#   powershell -NoProfile -ExecutionPolicy Bypass -STA -File tools\ui\Invoke-WindowSmokeTest.ps1 -SourcePath src -ReportPath <file>

param(
    [Parameter(Mandatory)][String]$SourcePath,
    [Parameter(Mandatory)][String]$ReportPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot\Import-AppSource.ps1" -SourcePath $SourcePath -AppFolder (Split-Path -Parent $ReportPath)

Set-Variable -Option Constant SmokeReport ([Hashtable]@{
        Tabs                = @()
        ProgressBarName     = ''
        LogName             = ''
        OpenAfterFailure    = $False
        TextAfterFailure    = ''
        ClosedByItself      = $False
        UnexpectedFailure   = ''
        UnexpectedMessage   = ''
        ReachedEndOfProgram = $False
    })

function Get-AccessibleName {
    param(
        [Parameter(Position = 0, Mandatory)][Windows.UIElement]$Element
    )

    return [Windows.Automation.Peers.UIElementAutomationPeer]::CreatePeerForElement($Element).GetName()
}

function Get-SmokeButton {
    param(
        [Parameter(Position = 0, Mandatory)][String]$Text
    )

    foreach ($Tab in $TAB_CONTROL.Items) {
        foreach ($Card in $Tab.Content.Content.Children) {
            foreach ($Item in $Card.Child.Children) {
                if ($Item -is [Windows.Controls.Button] -and $Item.Content -eq $Text) {
                    return $Item
                }
            }
        }
    }

    throw "No button '$Text' in the window"
}

# What reaches outside the window, replaced: another copy of the app, its files, a message that would wait for an answer
function Enter-AppInstance { return $True }
function Exit-AppInstance {}
function Reset-State {}
function Show-MessageBox {
    param([Parameter(Position = 0)][String]$Text)
    $SmokeReport.UnexpectedMessage = $Text
}

# The handler of 'Windows 11' and the other links to a page, which is to fail
function Open-InBrowser { throw 'SMOKE_TEST_FAILURE' }

# The app calls this once the window is drawn. An error here would be taken for one of a handler, and leave the window open
function Initialize-App {
    try {
        foreach ($Tab in $TAB_CONTROL.Items) {
            $Tab.IsSelected = $True
            $FORM.UpdateLayout()
            $SmokeReport.Tabs += @{
                Name          = [String]$Tab.Header
                Cards         = [Int]$Tab.Content.Content.Children.Count
                Height        = [Double]$Tab.Content.Content.ActualHeight
                CheckBoxNames = @($CHECKBOXES.Values | Where-Object { $Tab.Content.IsAncestorOf($_) } | ForEach-Object { Get-AccessibleName $_ })
            }
        }

        $SmokeReport.ProgressBarName = Get-AccessibleName $PROGRESSBAR
        $SmokeReport.LogName = Get-AccessibleName $LOG_BOX

        # Clicked as a screen reader does it, which WPF carries out as it does a mouse click: from its own event loop,
        # not from this function, so nothing here is there to catch the handler's error
        Set-Variable -Option Constant ButtonPeer ([Windows.Automation.Peers.ButtonAutomationPeer]::new((Get-SmokeButton 'Windows 11')))
        $ButtonPeer.GetPattern([Windows.Automation.Peers.PatternInterface]::Invoke).Invoke()

        # Once there is nothing else left to do, so after the click
        [Void]$FORM.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::ApplicationIdle, [Action] { Complete-SmokeTest })
    } catch {
        $SmokeReport.UnexpectedFailure = "$_"
        $FORM.Close()
    }
}

function Complete-SmokeTest {
    try {
        $SmokeReport.OpenAfterFailure = $FORM.IsVisible
        $SmokeReport.TextAfterFailure = [Windows.Documents.TextRange]::new($LOG_BOX.Document.ContentStart, $LOG_BOX.Document.ContentEnd).Text
    } catch {
        $SmokeReport.UnexpectedFailure = "$_"
    }

    $FORM.Add_Closed( { $SmokeReport.ClosedByItself = $True } )
    $FORM.Close()
}

$FORM.Opacity = 0
$FORM.ShowActivated = $False
$FORM.ShowInTaskbar = $False

# As in the app, where an error that is logged is not one that is thrown
$ErrorActionPreference = 'Continue'

try {
    foreach ($File in $ENTRY_POINT_FILES) {
        . ([ScriptBlock]::Create([IO.File]::ReadAllText($File.FullName)))
    }
    $SmokeReport.ReachedEndOfProgram = $True
} catch {
    $SmokeReport.UnexpectedFailure = "$_"
}

[IO.File]::WriteAllText($ReportPath, ($SmokeReport | ConvertTo-Json -Depth 4))
