Set-Variable -Scope Script -Name ASYNC -Value ([Hashtable]@{
        Running         = $False
        Cancelling      = $False
        Button          = $Null
        OriginalContent = $Null
        OnComplete      = $Null
        PS              = $Null
        Handle          = $Null
        Runspace        = $Null
        Timer           = $Null
    })

Set-Variable -Scope Script -Name ASYNC_USER_FUNCTIONS -Value $Null

# Every button that starts an operation, with whether it is enabled when no operation is running
Set-Variable -Scope Script -Name ASYNC_BUTTONS -Value ([Collections.Generic.Dictionary[Object, Bool]]::new())

# The colours of the running operation's button, which cancels it: red with white text, whatever the theme
Set-Variable -Scope Script -Name CANCEL_BUTTON_COLORS -Value ([Hashtable]@{
        ButtonBgColor           = '#C42B1C'
        ButtonHoverColor        = '#DA3B2B'
        ButtonPressedColor      = '#AC2618'
        ButtonBorderColor       = '#C42B1C'
        ButtonBorderBottomColor = '#00000000'
        ButtonTextColor         = '#FFFFFF'
        ButtonPressedTextColor  = '#FFFFFF'
    })

# Operations without a button (such as the startup update check) cannot be cancelled.
# OnComplete runs on the UI thread with the operation's output once it completes successfully —
# use it for anything that must touch the window, which the async runspace cannot do safely.
function Start-AsyncOperation {
    param(
        [Parameter(Position = 0, Mandatory)][ScriptBlock]$Operation,
        [Object]$Button,
        [Hashtable]$Variables = @{},
        [ScriptBlock]$OnComplete
    )

    if ($script:ASYNC.Running) {
        if ($Button -and $Button -eq $script:ASYNC.Button) {
            Stop-AsyncOperation
        } else {
            Write-LogWarning 'An operation is already in progress'
        }
        return
    }

    $script:ASYNC.Running = $True
    $script:ASYNC.Button = $Button
    $script:ASYNC.OnComplete = $OnComplete

    Update-AsyncButtonState

    # From an empty progress bar, which a reset still pending from the last operation must not empty midway
    Reset-ProgressBar

    if ($Button) {
        $script:ASYNC.OriginalContent = $Button.Content

        $Button.Content = "$(ConvertTo-Emoji '274C') Cancel"
        Set-Variable -Option Constant Converter ([Windows.Media.BrushConverter]::new())
        foreach ($Entry in $script:CANCEL_BUTTON_COLORS.GetEnumerator()) {
            $Button.Resources[$Entry.Key] = $Converter.ConvertFromString($Entry.Value)
        }
    }

    try {
        Set-Icon ([IconName]::Working)

        $script:ASYNC.Runspace = New-AsyncRunspace $Variables

        $script:ASYNC.PS = [PowerShell]::Create()
        $script:ASYNC.PS.Runspace = $script:ASYNC.Runspace

        # Enforce the same strict mode as the UI thread as its own statement, so a mistyped
        # variable or property fails loudly in async operations instead of passing silently.
        [void]$script:ASYNC.PS.AddScript({ Set-StrictMode -Version Latest })
        [void]$script:ASYNC.PS.AddStatement().AddScript($Operation)

        $script:ASYNC.Handle = $script:ASYNC.PS.BeginInvoke()

        $script:ASYNC.Timer = New-Object Windows.Threading.DispatcherTimer
        $script:ASYNC.Timer.Interval = [TimeSpan]::FromMilliseconds(100)
        # Caught here, as a tick that fails would be the timer's last, and the operation would never end on screen
        $script:ASYNC.Timer.Add_Tick({ try { Update-AsyncOperationState } catch { Write-UnhandledError $_ } })
        $script:ASYNC.Timer.Start()
    } catch {
        # Without this the operation would count as running for good, and no other could start
        Reset-AsyncOperation
        throw
    }
}


# A runspace with what an operation needs of the app: its functions, its constants, the window and the operation's variables
function New-AsyncRunspace {
    param(
        [Parameter(Position = 0, Mandatory)][Hashtable]$Variables
    )

    [Management.Automation.Runspaces.InitialSessionState]$ISS = [Management.Automation.Runspaces.InitialSessionState]::CreateDefault()

    # Copy user-defined functions into the new runspace so async operations can call
    # any function (logging, downloads, config, etc.) without maintaining a whitelist.
    # Built-in/default functions are excluded to reduce overhead.
    if ($Null -eq $script:ASYNC_USER_FUNCTIONS) {
        Set-Variable -Option Constant DefaultFunctions ([String[]]@(
                [Management.Automation.Runspaces.InitialSessionState]::CreateDefault().Commands |
                    Where-Object { $_ -is [Management.Automation.Runspaces.SessionStateFunctionEntry] } |
                    ForEach-Object { $_.Name }
            )
        )
        Set-Variable -Scope Script ASYNC_USER_FUNCTIONS @(Get-ChildItem Function: | Where-Object { $_.Name -notin $DefaultFunctions })
    }

    foreach ($Func in $script:ASYNC_USER_FUNCTIONS) {
        $ISS.Commands.Add(
            [Management.Automation.Runspaces.SessionStateFunctionEntry]::new(
                $Func.Name, $Func.ScriptBlock.ToString()
            )
        )
    }

    [Management.Automation.Runspaces.Runspace]$Runspace = [runspacefactory]::CreateRunspace($ISS)
    $Runspace.ApartmentState = [Threading.ApartmentState]::STA
    $Runspace.Open()

    $Runspace.SessionStateProxy.SetVariable('FORM', $FORM)
    $Runspace.SessionStateProxy.SetVariable('PROGRESSBAR', $PROGRESSBAR)
    $Runspace.SessionStateProxy.SetVariable('LOG', $LOG)
    $Runspace.SessionStateProxy.SetVariable('LOG_BOX', $LOG_BOX)
    $Runspace.SessionStateProxy.SetVariable('ACTIVITIES', [Collections.Stack]@())
    $Runspace.SessionStateProxy.SetVariable('CURRENT_TASK', $Null)

    # The operation reaches the window only through this delegate, which this runspace created (Invoke-OnDispatcher)
    $Runspace.SessionStateProxy.SetVariable('UI_THREAD_COMMAND', $UI_THREAD_COMMAND)

    # Propagate the UI thread's error preference so async operations fail the same way
    # synchronous code would; strict mode is enforced separately, by Start-AsyncOperation.
    $Runspace.SessionStateProxy.SetVariable('ErrorActionPreference', $ErrorActionPreference)

    foreach ($PathVar in @('PATH_WORKING_DIR', 'PATH_TEMP_DIR', 'PATH_SYSTEM_32', 'PATH_APP_DIR',
            'PATH_REPORT_DIR', 'PATH_OFFICE_C2R_CLIENT_EXE', 'PATH_OOSHUTUP10')) {
        try {
            $Runspace.SessionStateProxy.SetVariable($PathVar, (Get-Variable $PathVar -ValueOnly -ErrorAction SilentlyContinue))
        } catch { $null = $_ }
    }

    foreach ($SysVar in @('OS_VERSION', 'OPERATING_SYSTEM', 'IS_LAPTOP', 'SYSTEM_LANGUAGE',
            'ICON_DEFAULT', 'ICON_WORKING', 'VERSION', 'AV_WARNINGS_SHOWN')) {
        try {
            $Runspace.SessionStateProxy.SetVariable($SysVar, (Get-Variable $SysVar -ValueOnly -ErrorAction SilentlyContinue))
        } catch { $null = $_ }
    }

    Get-Variable -Name 'CONFIG_*' -Scope Script -ErrorAction SilentlyContinue | ForEach-Object {
        try {
            $Runspace.SessionStateProxy.SetVariable($_.Name, $_.Value)
        } catch { $null = $_ }
    }

    foreach ($Entry in $Variables.GetEnumerator()) {
        $Runspace.SessionStateProxy.SetVariable($Entry.Key, $Entry.Value)
    }

    return $Runspace
}


function Update-AsyncOperationState {
    # Checked before the streams are read: an operation that ends while they are being read may have written more since,
    # which the next tick forwards before it completes the operation
    Set-Variable -Option Constant IsCompleted ([Bool]$script:ASYNC.Handle.IsCompleted)

    # ReadAll takes the records out as it returns them, so that one that fails to be forwarded is not tried again on every
    # tick. It does not wait for new ones, as enumerating the collection does while it is open, which freezes the UI
    foreach ($InformationRecord in $script:ASYNC.PS.Streams.Information.ReadAll()) {
        Write-Host $InformationRecord.MessageData
    }

    # Write-LogWarning and Write-LogError already write to the form log — forward only records from
    # other sources, which would otherwise reach nothing but the console hidden outside dev mode
    foreach ($WarningRecord in $script:ASYNC.PS.Streams.Warning.ReadAll()) {
        Write-Host "WARNING: $($WarningRecord.Message)" -ForegroundColor Yellow
        if (-not (Test-LoggerRecord $WarningRecord)) {
            Write-FormLog ([LogLevel]::WARN) (Format-Message ([LogLevel]::WARN) $WarningRecord.Message)
        }
    }

    # A failing operation also writes its terminating error to the error stream —
    # Complete-AsyncOperation reports that one, so it is not forwarded here
    Set-Variable -Option Constant FailureReason ([Exception]$script:ASYNC.PS.InvocationStateInfo.Reason)

    foreach ($ErrorRecord in $script:ASYNC.PS.Streams.Error.ReadAll()) {
        Write-Host "ERROR: $($ErrorRecord.Exception.Message)" -ForegroundColor Red
        [Bool]$IsFailureReason = $FailureReason -is [Management.Automation.IContainsErrorRecord] -and [Object]::ReferenceEquals($ErrorRecord, $FailureReason.ErrorRecord)
        if (-not $IsFailureReason -and -not (Test-LoggerRecord $ErrorRecord)) {
            Write-FormLog ([LogLevel]::ERROR) (Format-Message ([LogLevel]::ERROR) $ErrorRecord.Exception.Message)
        }
    }

    if ($IsCompleted) {
        Complete-AsyncOperation
    }
}


function Test-LoggerRecord {
    param(
        [Parameter(Position = 0, Mandatory)][Object]$Record
    )

    Set-Variable -Option Constant Invocation ([Management.Automation.InvocationInfo]$Record.InvocationInfo)

    return [Bool]($Invocation -and $Invocation.MyCommand -and $Invocation.MyCommand.Name -in @('Write-LogWarning', 'Write-LogError'))
}


function Complete-AsyncOperation {
    $script:ASYNC.Timer.Stop()

    Set-Variable -Option Constant State ([Management.Automation.PSInvocationState]$script:ASYNC.PS.InvocationStateInfo.State)
    Set-Variable -Option Constant OnComplete ([ScriptBlock]$script:ASYNC.OnComplete)
    [PSObject[]]$Output = @()

    # The timer has stopped, so nothing would try again: whatever fails here, the operation is over
    try {
        if ($State -eq 'Stopped') {
            Write-LogInfo 'Operation cancelled'
            Invoke-WriteProgress -Id 1 -Activity 'Cancelled' -Completed
        } elseif ($State -eq 'Failed') {
            Write-LogError "Operation failed: $($script:ASYNC.PS.InvocationStateInfo.Reason.Message)"
        }

        # Only a completed operation has output to collect: for a failed one, EndInvoke would throw the error already
        # reported above a second time
        if ($State -eq 'Completed') {
            try { $Output = @($script:ASYNC.PS.EndInvoke($script:ASYNC.Handle)) } catch {
                Write-LogError "Async operation error: $($_.Exception.Message)"
            }
        }
    } finally {
        Reset-AsyncOperation
    }

    # Completed, failed or cancelled, the progress bar shows how it ended for a moment, then empties
    Start-ProgressBarReset

    if ($OnComplete -and $State -eq 'Completed') {
        & $OnComplete $Output
    }
}


# Back to no operation running: its button starts it again rather than cancels it, and every button is as it was
function Reset-AsyncOperation {
    Set-Variable -Option Constant Button ([Object]$script:ASYNC.Button)
    Set-Variable -Option Constant OriginalContent ([Object]$script:ASYNC.OriginalContent)

    Set-Variable -Option Constant Resources ([Object[]]@($script:ASYNC.PS, $script:ASYNC.Runspace))

    $script:ASYNC.Running = $False
    $script:ASYNC.Cancelling = $False
    $script:ASYNC.Button = $Null
    $script:ASYNC.OriginalContent = $Null
    $script:ASYNC.OnComplete = $Null
    $script:ASYNC.PS = $Null
    $script:ASYNC.Handle = $Null
    $script:ASYNC.Runspace = $Null
    $script:ASYNC.Timer = $Null

    if ($Button) {
        $Button.Content = $OriginalContent
        foreach ($Key in $script:CANCEL_BUTTON_COLORS.Keys) {
            $Button.Resources.Remove($Key)
        }
    }

    Update-AsyncButtonState

    Set-Icon ([IconName]::Default)

    foreach ($Resource in $Resources) {
        if ($Resource) {
            $Resource.Dispose()
        }
    }
}


function Stop-AsyncOperation {
    if ($script:ASYNC.Running -and $script:ASYNC.PS -and -not $script:ASYNC.Cancelling) {
        Write-LogWarning 'Cancelling operation...'

        $script:ASYNC.Cancelling = $True
        Update-AsyncButtonState

        # Without waiting: the operation may itself be waiting for the UI thread (Invoke-OnDispatcher), or be in a call
        # it cannot be stopped in. The timer completes it once it has stopped
        [Void]$script:ASYNC.PS.BeginStop($Null, $Null)
    }
}


# A button that starts an operation is disabled while another one runs, so a click is never turned away. The
# running operation's own button stays enabled, as the one that cancels it, until it is cancelling
function Register-AsyncButton {
    param(
        [Parameter(Position = 0, Mandatory)][Object]$Button
    )

    $script:ASYNC_BUTTONS[$Button] = $Button.IsEnabled
}


# Enables or disables a button for a reason of its own, such as having nothing selected to apply. A button
# that starts an operation keeps the state for when no operation is running, and takes it then
function Set-ButtonEnabled {
    param(
        [Parameter(Position = 0, Mandatory)][Object]$Button,
        [Parameter(Position = 1, Mandatory)][Bool]$Enabled
    )

    if ($script:ASYNC_BUTTONS.ContainsKey($Button)) {
        $script:ASYNC_BUTTONS[$Button] = $Enabled
        Update-AsyncButtonState
    } else {
        $Button.IsEnabled = $Enabled
    }
}


function Update-AsyncButtonState {
    foreach ($Entry in $script:ASYNC_BUTTONS.GetEnumerator()) {
        if ($script:ASYNC.Running) {
            $Entry.Key.IsEnabled = $Entry.Key -eq $script:ASYNC.Button -and -not $script:ASYNC.Cancelling
        } else {
            $Entry.Key.IsEnabled = $Entry.Value
        }
    }
}
