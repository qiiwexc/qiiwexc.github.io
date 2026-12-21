# The window and its tabs

Each tab is data: `src/2-ui/<Tab>.ps1` defines a `TAB_<NAME>` hashtable of cards, and each card
lists its items — buttons with their `Action`, their options and an optional centred "Start
after download" checkbox (`StartAfterDownload`), and standalone checkboxes. `New-Tab`
(`src/1-components/Tab.ps1`) renders a definition through the component functions, which add
to the panel they are given and return what they made. It rejects unknown keys, a missing
`Action` or `Name` and duplicate names, puts every checkbox into `$CHECKBOXES` under its `Name`,
and every button given a `Name` into `$BUTTONS`.

## Layout

- Placement follows from the definition: a button's options join its "Start after download"
  group when it has one and sit in the card otherwise, and every button after a card's first
  item is spaced from what comes before it.
- The window's height follows from the tabs too: once laid out, before it is drawn,
  `Set-WindowHeight` makes it tall enough for the tallest tab to show without scrolling (as far
  as the screen allows), so adding, moving or removing cards needs no size change.
- A change to the components, the renderer, the definitions' layout or `Form.ps1` that should
  not change how the window looks is checked with `.\test-visual.bat`: it renders every tab in
  the light, dark and high contrast themes from `HEAD` and from the working tree, and compares
  them pixel for pixel (differences land in `build/ui-snapshots/diff`). Close the app first: the
  renderer runs `Show window.ps1`, which takes the app's single-instance mutex (below), so with the
  app open it waits a few seconds and shows "already running" before it renders.

## Opening and closing

- One copy runs at a time in a session. Before the window opens, and so before `Initialize-App`
  empties the folder for reports, `Show window.ps1` takes the `Local\qiiwexc` mutex
  (`Enter-AppInstance`) and holds it until the window has closed. It waits a few seconds for a copy
  that is restarting into a new version; a second copy that started on its own says the app is
  already running and exits.
- Closing the window while an operation runs that its button could cancel asks first
  (`Confirm-AppExit`), and Yes cancels the operation. WPF runs every `Closing` handler even when
  one of them cancels the close, so what has to happen only once the window closes for good, such
  as `Reset-State`, is a `Closed` handler.

## The app's folders

- `$PATH_APP_DIR` is where downloads are checked and the tools among them started. It is a folder
  of this run's own under `C:\ProgramData`, which `Initialize-AppDirectory` creates with write
  access for the system and administrators only: in a folder of the user's, a program running
  without elevation could swap a file between the check and the elevated start. Never start a
  download elevated from anywhere else, and never add write access to it. The one exception is the
  app itself: the launcher lies wherever the user keeps it, and unpacks the script into the user's
  temp folder.
- The folder is not in `C:\Windows\Temp`, although a standard user has few rights there: Windows
  Explorer gives a user full control of it when they click Continue to open it, and then they can
  rename any folder in it and put another in its place.
- What belongs to the user leaves it through `Move-OutOfAppDirectory`, which copies rather than
  moves, because a moved file would keep the folder's permissions. A download is checked before it
  leaves.
- A path in a folder of the user's goes to a cmdlet as `-LiteralPath`: `-Path`, which a path without
  a parameter name is, takes the square brackets in a name such as `Tools [usb]` for a wildcard.
- `$PATH_REPORT_DIR`, in the user's temp folder, is for files the app only hands to a program
  that runs as the user, such as the battery report to the browser.
- The tools outlive the app, so the folder is not removed as the app closes: a later start
  removes the ones no longer in use (`Remove-OldAppDirectory`).
- `Start-Process` gets a full path (`"$PATH_SYSTEM_32\..."` for Windows' own programs), and
  PowerShell is started with `-NoProfile`: a bare name is looked up in folders the user can write
  to, and the profile is a script of the user's. `tools/Bundle.Tests.ps1` fails on a bare name.

## Keyboard

- Every style in `Form.ps1` for a control that takes focus sets `FocusVisualStyle`: `FocusVisual`
  outside the control, the inset ones for the title bar's buttons, where the window ends. WPF's
  default is a dashed rectangle in the system's control text colour, which the dark theme hides.
  The log hides its caret, so its border shows the focus instead. A focus visual appears only after
  keyboard input, so `.\test-visual.bat` never sees one: check a change to them on the real window.
- The window has no caption, so Windows opens its window menu neither on Alt+Space nor on a right
  click on the title bar. `Form.ps1` opens it for both (`ShowWindowMenu`): its Move and Size, then
  the arrow keys, are how the window is moved and resized without a mouse.

## Accessibility

- A screen reader reads a control out of its place in the window, so its name has to say what its
  place shows. `New-Tab` names a button's options after the button (`Start after download: Rufus`)
  and gives every button its card's title as help text; a control in `Form.ps1` without a text of
  its own sets `AutomationProperties.Name`. `tools/ui/Window.Tests.ps1` fails on two checkboxes of
  a tab with the same name.
- Text follows the text size of Windows' accessibility settings, which WPF does not do on its own:
  a font size comes from the `FONT_SIZE_*` constants, which `Get-TextScale` scales as the app
  starts, as it does the width of a card and of the window. What holds text gets a `MinHeight`,
  never a `Height`, or larger text is cut off.
- Text is faded by a colour of the theme (`LabelColor`), never by `Opacity`: a high contrast theme
  has to be able to show it in full.

## Handlers and async operations

- Handlers read checkboxes at click time (`$CHECKBOXES.StartVentoy.IsChecked`). A checkbox that
  enables others has `OnClick = { Set-CheckboxState -Control $this -Dependant $CHECKBOXES.<Name> }`.
- A web page, or a browser, is never started with `Start-Process`: the app runs elevated, and so
  would the browser, whatever it goes on to load. `Open-InBrowser` and `Start-FromShell` hand it
  to the session's shell instead, which starts it as the signed-in user, unelevated. A local file
  goes that way only when the app runs as that user, because a standard user can elevate it with
  an administrator's credentials, and the shell's user then cannot read that administrator's temp
  folder.
- An error that a handler lets out reaches `Add-UnhandledErrorHandler` (`UnhandledError.ps1`),
  which logs it and keeps the window open; without it, the window would close without a word. The
  tick of a `DispatcherTimer` catches its own errors and hands them to `Write-UnhandledError`, as
  WPF does not start a timer again after a tick that failed.
- Only one async operation runs at a time. `New-Tab` registers every button whose `Action`
  calls `Start-AsyncOperation` (`Register-AsyncButton`); while an operation runs, all of them
  are disabled except the one that started it, which turns into its Cancel button until the
  cancellation is under way. A handler that enables or disables such a button for a reason of
  its own, such as nothing being selected to apply, goes through
  `Set-ButtonEnabled $BUTTONS.<Name>`, never `IsEnabled`, so that the state survives an
  operation.
- An operation reaches the window only through
  `Invoke-OnDispatcher 'Command-Name' @{ Parameter = $Value }`, which runs that function on the
  UI thread through a delegate the UI thread's runspace created, so only data crosses threads.
  Never hand a dispatcher a script block from the async runspace: once the operation is being
  cancelled, running it waits for that runspace while the operation waits for the UI thread, and
  the window freezes. `Invoke-OnDispatcher.Tests.ps1` fails on any other code that calls into a
  dispatcher. The functions that touch the window (`Add-FormLogEntry`, `Set-ProgressBarValue`,
  `Set-FormIcon`) run only that way.
- `Start-AsyncOperation` copies function bodies into its runspace, not the handler's scope, so
  an operation gets only what is passed with `-Variables` (and the app-wide variables it
  injects). The app's enums (`[LogLevel]`, `[IconName]`) resolve there only inside those
  functions, not in the operation's own script block. `Start-AsyncOperation.Tests.ps1` runs real
  operations, pumping the dispatcher as the window would, so a change to what the runspace is
  given, or to how an operation completes, fails or is cancelled, shows there.
  `src/2-ui/Tabs.Tests.ps1` fails on a variable that is not passed, on a checkbox or a named
  button that is read but not defined, or defined but never read, and on a button that starts an
  operation without being registered.
