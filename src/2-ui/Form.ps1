[String]$XAML_FORM = @"
<Window
    xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    Title="$($HOST.UI.RawUI.WindowTitle)"
    MinWidth="$FORM_MIN_WIDTH" Width="$FORM_MIN_WIDTH"
    WindowStartupLocation="CenterScreen"
    WindowStyle="None" AllowsTransparency="True" Background="Transparent"
    ResizeMode="CanResizeWithGrip">

    <Window.Resources>

        <!-- Keyboard focus: Windows 11's focus rectangle, 2 pixels in the text colour around the control, which stands out
             on the background in every theme, a high contrast one included. WPF draws it only for focus moved by the
             keyboard. The title bar's buttons get it inside their edges, where the window ends, rounded with the window's
             corner for the close button -->
        <Style x:Key="FocusVisual">
            <Setter Property="Control.Template">
                <Setter.Value>
                    <ControlTemplate>
                        <Rectangle Margin="-3" RadiusX="7" RadiusY="7" StrokeThickness="2" SnapsToDevicePixels="True"
                                   Stroke="{DynamicResource FgColor}" />
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="FocusVisualInset">
            <Setter Property="Control.Template">
                <Setter.Value>
                    <ControlTemplate>
                        <Border Margin="1" BorderThickness="2" SnapsToDevicePixels="True" BorderBrush="{DynamicResource FgColor}" />
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="FocusVisualCloseButton">
            <Setter Property="Control.Template">
                <Setter.Value>
                    <ControlTemplate>
                        <Border Margin="1" BorderThickness="2" CornerRadius="0,6,0,0" SnapsToDevicePixels="True"
                                BorderBrush="{DynamicResource FgColor}" />
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Button: Windows 11's standard, neutral button; the accent colour is left to the checkboxes and the like -->
        <Style x:Key="Win11Button" TargetType="Button">
            <Setter Property="FocusVisualStyle" Value="{StaticResource FocusVisual}" />
            <Setter Property="Background" Value="{DynamicResource ButtonBgColor}" />
            <Setter Property="Foreground" Value="{DynamicResource ButtonTextColor}" />
            <Setter Property="BorderThickness" Value="1" />
            <Setter Property="BorderBrush" Value="{DynamicResource ButtonBorderColor}" />
            <Setter Property="FontFamily" Value="Segoe UI" />
            <Setter Property="FontSize" Value="$FONT_SIZE_BUTTON" />
            <Setter Property="Padding" Value="16,4" />
            <Setter Property="Margin" Value="0,4,0,4" />
            <Setter Property="MinHeight" Value="32" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="HorizontalAlignment" Value="Stretch" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Grid>
                            <Border x:Name="border"
                                    Background="{TemplateBinding Background}"
                                    BorderBrush="{TemplateBinding BorderBrush}"
                                    BorderThickness="{TemplateBinding BorderThickness}"
                                    CornerRadius="4"
                                    Padding="{TemplateBinding Padding}">
                                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                            </Border>
                            <!-- The darker bottom edge of a raised control, over the border; gone while pressed -->
                            <Border x:Name="elevation"
                                    BorderBrush="{DynamicResource ButtonBorderBottomColor}"
                                    BorderThickness="0,0,0,1"
                                    CornerRadius="4"
                                    IsHitTestVisible="False" />
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="border" Property="Background" Value="{DynamicResource ButtonHoverColor}" />
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="border" Property="Background" Value="{DynamicResource ButtonPressedColor}" />
                                <Setter TargetName="elevation" Property="Visibility" Value="Collapsed" />
                                <Setter Property="Foreground" Value="{DynamicResource ButtonPressedTextColor}" />
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="border" Property="Background" Value="{DynamicResource ButtonDisabledColor}" />
                                <Setter TargetName="elevation" Property="Visibility" Value="Collapsed" />
                                <Setter Property="Foreground" Value="{DynamicResource ButtonTextDisabledColor}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Title Bar Button -->
        <Style x:Key="TitleBarButton" TargetType="Button">
            <Setter Property="FocusVisualStyle" Value="{StaticResource FocusVisualInset}" />
            <Setter Property="Background" Value="Transparent" />
            <Setter Property="Foreground" Value="{DynamicResource FgColor}" />
            <Setter Property="BorderThickness" Value="0" />
            <Setter Property="Width" Value="46" />
            <Setter Property="MinHeight" Value="32" />
            <Setter Property="FontFamily" Value="Segoe MDL2 Assets" />
            <Setter Property="FontSize" Value="10" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="border" Background="{TemplateBinding Background}" BorderThickness="0">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="border" Property="Background" Value="{DynamicResource TitleBarHoverColor}" />
                                <Setter Property="Foreground" Value="{DynamicResource TitleBarHoverTextColor}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Close Button -->
        <Style x:Key="CloseButton" TargetType="Button" BasedOn="{StaticResource TitleBarButton}">
            <Setter Property="FocusVisualStyle" Value="{StaticResource FocusVisualCloseButton}" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="border" Background="{TemplateBinding Background}" BorderThickness="0" CornerRadius="0,7,0,0">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="border" Property="Background" Value="{DynamicResource CloseHoverColor}" />
                                <Setter Property="Foreground" Value="{DynamicResource CloseHoverTextColor}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- CheckBox -->
        <Style x:Key="Win11CheckBox" TargetType="CheckBox">
            <Setter Property="FocusVisualStyle" Value="{StaticResource FocusVisual}" />
            <Setter Property="Foreground" Value="{DynamicResource FgColor}" />
            <Setter Property="FontFamily" Value="Segoe UI" />
            <Setter Property="FontSize" Value="$FONT_SIZE_NORMAL" />
            <Setter Property="Margin" Value="0,3,0,3" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                            <Border x:Name="checkBorder"
                                    Width="18" Height="18"
                                    CornerRadius="4"
                                    BorderThickness="1"
                                    BorderBrush="{DynamicResource CheckBoxBorderColor}"
                                    Background="{DynamicResource CheckBoxBgColor}"
                                    Margin="0,0,8,0">
                                <TextBlock x:Name="checkMark"
                                           Text="&#xE73E;"
                                           FontFamily="Segoe MDL2 Assets"
                                           FontSize="12"
                                           Foreground="{DynamicResource AccentTextColor}"
                                           HorizontalAlignment="Center"
                                           VerticalAlignment="Center"
                                           Visibility="Collapsed" />
                            </Border>
                            <ContentPresenter VerticalAlignment="Center" />
                        </StackPanel>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="checkBorder" Property="Background" Value="{DynamicResource AccentColor}" />
                                <Setter TargetName="checkBorder" Property="BorderBrush" Value="{DynamicResource AccentColor}" />
                                <Setter TargetName="checkMark" Property="Visibility" Value="Visible" />
                            </Trigger>
                            <MultiTrigger>
                                <MultiTrigger.Conditions>
                                    <Condition Property="IsChecked" Value="True" />
                                    <Condition Property="IsMouseOver" Value="True" />
                                </MultiTrigger.Conditions>
                                <Setter TargetName="checkBorder" Property="Background" Value="{DynamicResource AccentHoverColor}" />
                                <Setter TargetName="checkBorder" Property="BorderBrush" Value="{DynamicResource AccentHoverColor}" />
                            </MultiTrigger>
                            <MultiTrigger>
                                <MultiTrigger.Conditions>
                                    <Condition Property="IsChecked" Value="False" />
                                    <Condition Property="IsMouseOver" Value="True" />
                                </MultiTrigger.Conditions>
                                <Setter TargetName="checkBorder" Property="Background" Value="{DynamicResource CheckBoxHoverColor}" />
                            </MultiTrigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Opacity" Value="0.5" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- TabControl -->
        <Style TargetType="TabControl">
            <Setter Property="Background" Value="Transparent" />
            <Setter Property="BorderThickness" Value="0" />
            <Setter Property="Padding" Value="0" />
        </Style>

        <!-- TabItem -->
        <Style TargetType="TabItem">
            <Setter Property="FocusVisualStyle" Value="{StaticResource FocusVisual}" />
            <Setter Property="Foreground" Value="{DynamicResource FgColor}" />
            <Setter Property="FontFamily" Value="Segoe UI" />
            <Setter Property="FontSize" Value="$FONT_SIZE_NORMAL" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="TabItem">
                        <Border x:Name="tabBorder"
                                Background="Transparent"
                                CornerRadius="4,4,0,0"
                                Padding="12,6,12,6"
                                Margin="2,0,2,0"
                                Cursor="Hand">
                            <ContentPresenter ContentSource="Header" HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="tabBorder" Property="Background" Value="{DynamicResource CardBgColor}" />
                                <Setter Property="Foreground" Value="{DynamicResource AccentColor}" />
                            </Trigger>
                            <MultiTrigger>
                                <MultiTrigger.Conditions>
                                    <Condition Property="IsSelected" Value="False" />
                                    <Condition Property="IsMouseOver" Value="True" />
                                </MultiTrigger.Conditions>
                                <Setter TargetName="tabBorder" Property="Background" Value="{DynamicResource TabHoverColor}" />
                            </MultiTrigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- ScrollBar: half as wide as a standard one, which Windows' own style holds every scroll bar to through
             MinWidth, whatever Width says. The thumb is as wide as the scroll bar less its padding, 1 pixel apart from
             what it scrolls -->
        <Style TargetType="ScrollBar">
            <Setter Property="MinWidth" Value="0" />
            <Setter Property="Width" Value="8" />
            <Setter Property="Padding" Value="1,0,0,0" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ScrollBar">
                        <Track x:Name="PART_Track" IsDirectionReversed="True" Margin="{TemplateBinding Padding}">
                            <Track.Thumb>
                                <Thumb>
                                    <Thumb.Style>
                                        <Style TargetType="Thumb">
                                            <Setter Property="Template">
                                                <Setter.Value>
                                                    <ControlTemplate TargetType="Thumb">
                                                        <Border x:Name="thumbBorder"
                                                                CornerRadius="4"
                                                                Background="{DynamicResource ScrollBarThumbColor}" />
                                                        <ControlTemplate.Triggers>
                                                            <Trigger Property="IsMouseOver" Value="True">
                                                                <Setter TargetName="thumbBorder" Property="Background" Value="{DynamicResource ScrollBarThumbHoverColor}" />
                                                            </Trigger>
                                                        </ControlTemplate.Triggers>
                                                    </ControlTemplate>
                                                </Setter.Value>
                                            </Setter>
                                        </Style>
                                    </Thumb.Style>
                                </Thumb>
                            </Track.Thumb>
                        </Track>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- ProgressBar -->
        <Style TargetType="ProgressBar">
            <Setter Property="Foreground" Value="{DynamicResource AccentColor}" />
            <Setter Property="Background" Value="{DynamicResource BorderColor}" />
            <Setter Property="BorderThickness" Value="0" />
            <Setter Property="Height" Value="8" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ProgressBar">
                        <Grid>
                            <Border x:Name="PART_Track" Background="{TemplateBinding Background}" CornerRadius="4" />
                            <Border x:Name="PART_Indicator"
                                    Background="{TemplateBinding Foreground}"
                                    CornerRadius="4"
                                    HorizontalAlignment="Left" />
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

    </Window.Resources>

    <Border x:Name="WindowBorder"
            BorderBrush="{DynamicResource BorderColor}"
            BorderThickness="1"
            CornerRadius="8"
            Background="{DynamicResource BgColor}">

        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto" MinHeight="32" />
                <RowDefinition Height="*" />
                <RowDefinition Height="Auto" />
            </Grid.RowDefinitions>

            <!-- Title Bar -->
            <Grid x:Name="TitleBar" Grid.Row="0" Background="Transparent">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*" />
                    <ColumnDefinition Width="Auto" />
                    <ColumnDefinition Width="Auto" />
                </Grid.ColumnDefinitions>

                <TextBlock Grid.Column="0"
                           Text="$($HOST.UI.RawUI.WindowTitle)"
                           Foreground="{DynamicResource FgColor}"
                           FontFamily="Segoe UI"
                           FontSize="$FONT_SIZE_NORMAL"
                           VerticalAlignment="Center"
                           Margin="12,0,0,0" />

                <Button x:Name="MinimizeButton" Grid.Column="1"
                        Content="&#xE949;"
                        AutomationProperties.Name="Minimize"
                        Style="{StaticResource TitleBarButton}" />

                <Button x:Name="CloseButton" Grid.Column="2"
                        Content="&#xE8BB;"
                        AutomationProperties.Name="Close"
                        Style="{StaticResource CloseButton}" />
            </Grid>

            <!-- Tab Content -->
            <TabControl x:Name="TabControl" Grid.Row="1" Margin="8,0,8,0" />

            <!-- Bottom: Progress + Log -->
            <Grid Grid.Row="2" Margin="8,4,8,8">
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto" />
                    <RowDefinition Height="180" />
                </Grid.RowDefinitions>

                <ProgressBar x:Name="ProgressBar" Grid.Row="0" Margin="0,0,0,4" AutomationProperties.Name="Progress" />

                <!-- The log hides its caret, so with the focus in it, its border shows it instead -->
                <Border Grid.Row="1"
                        Background="{DynamicResource LogBgColor}"
                        CornerRadius="4"
                        BorderThickness="1"
                        Padding="4">
                    <Border.Style>
                        <Style TargetType="Border">
                            <Setter Property="BorderBrush" Value="{DynamicResource BorderColor}" />
                            <Style.Triggers>
                                <Trigger Property="IsKeyboardFocusWithin" Value="True">
                                    <Setter Property="BorderBrush" Value="{DynamicResource FgColor}" />
                                </Trigger>
                            </Style.Triggers>
                        </Style>
                    </Border.Style>
                    <RichTextBox x:Name="LogTextBox"
                                 AutomationProperties.Name="Log"
                                 IsReadOnly="True"
                                 IsReadOnlyCaretVisible="False"
                                 Background="Transparent"
                                 BorderThickness="0"
                                 Foreground="{DynamicResource LogFgColor}"
                                 FontFamily="Consolas"
                                 FontSize="$FONT_SIZE_LOG"
                                 Padding="0"
                                 VerticalScrollBarVisibility="Auto">
                        <FlowDocument PagePadding="0">
                            <Paragraph Margin="0" />
                        </FlowDocument>
                    </RichTextBox>
                </Border>
            </Grid>
        </Grid>
    </Border>
</Window>
"@

Set-Variable -Option Constant FORM ([Windows.Window]([Windows.Markup.XamlReader]::Parse($XAML_FORM)))

# Never larger than the screen (a 1366x768 laptop, or 150% scaling on 1080p): the log and progress bar
# at the bottom must stay reachable. The tab pages scroll, and the window can be resized from its grip.
# It starts as tall as the screen allows and, once laid out, shrinks to fit its tallest tab
Set-Variable -Option Constant WorkArea ([Windows.Rect][Windows.SystemParameters]::WorkArea)
$FORM.MinWidth = [Math]::Min($FORM.MinWidth, $WorkArea.Width)
$FORM.Width = [Math]::Min($FORM.Width, $WorkArea.Width)
$FORM.Height = $WorkArea.Height

Set-ThemeResources $FORM

Set-Variable -Option Constant TAB_CONTROL ([Windows.Controls.TabControl]$FORM.FindName('TabControl'))
Set-Variable -Option Constant PROGRESSBAR ([Windows.Controls.ProgressBar]$FORM.FindName('ProgressBar'))
Set-Variable -Option Constant LOG_BOX ([Windows.Controls.RichTextBox]$FORM.FindName('LogTextBox'))
Set-Variable -Option Constant LOG ([Windows.Documents.Paragraph]$LOG_BOX.Document.Blocks.FirstBlock)
Set-Variable -Option Constant TitleBar ([Windows.Controls.Grid]$FORM.FindName('TitleBar'))

$FORM.Icon = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon(
    $ICON_DEFAULT.Handle,
    [Windows.Int32Rect]::Empty,
    [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions()
)

$FORM.FindName('MinimizeButton').Add_Click( { $FORM.WindowState = 'Minimized' } )
$FORM.FindName('CloseButton').Add_Click( { $FORM.Close() } )

$TitleBar.Add_MouseLeftButtonDown( {
        try { $FORM.DragMove() } catch { $null = $_ }
    } )

# Windows opens the window menu (Restore, Move, Size, Minimise, Maximise, Close) from a caption, which this window draws
# itself, so Alt+Space and a right click on the title bar open it here. Move and Size then take the arrow keys, which is
# how the window is moved and sized from the keyboard. The menu opens at a point of the title bar, which ShowSystemMenu
# takes on the screen in device-independent pixels, where PointToScreen gives device pixels
Set-Variable -Option Constant ShowWindowMenu ([ScriptBlock] {
        param(
            [Parameter(Position = 0, Mandatory)][Windows.Point]$Position
        )

        Set-Variable -Option Constant ScreenPosition ([Windows.Point]$TitleBar.PointToScreen($Position))
        Set-Variable -Option Constant FromDevice ([Windows.Media.Matrix][Windows.PresentationSource]::FromVisual($FORM).CompositionTarget.TransformFromDevice)
        [Windows.SystemCommands]::ShowSystemMenu($FORM, $FromDevice.Transform($ScreenPosition))
    })

$FORM.Add_PreviewKeyDown( {
        [Windows.Input.KeyEventArgs]$KeyEvent = $args[1]
        if ($KeyEvent.Key -eq [Windows.Input.Key]::System -and $KeyEvent.SystemKey -eq [Windows.Input.Key]::Space -and
            [Windows.Input.Keyboard]::Modifiers -eq [Windows.Input.ModifierKeys]::Alt) {
            $KeyEvent.Handled = $True
            & $ShowWindowMenu ([Windows.Point]::new(0, $TitleBar.ActualHeight))
        }
    } )
$TitleBar.Add_MouseRightButtonUp( { & $ShowWindowMenu $args[1].GetPosition($TitleBar) } )

# A window that cannot be fitted to its tabs stays as tall as the screen, which still shows everything
$FORM.Add_Loaded( {
        try {
            Set-WindowHeight -Window $FORM -TabControl $TAB_CONTROL -MaxHeight $WorkArea.Height
        } catch {
            Write-LogWarning "Failed to fit the window to its tabs: $_"
        }
    } )
$FORM.Add_ContentRendered( { Initialize-App } )
# Every handler of Closing runs, whichever of them cancels it: what has to happen only once the window is closing for
# good runs on Closed
$FORM.Add_Closing( {
        if (-not (Confirm-AppExit)) {
            $args[1].Cancel = $True
        }
    } )
$FORM.Add_Closed( { Reset-State } )

# Light and dark mode arrive as a General change, a high contrast theme as Accessibility and Color
Set-Variable -Option Constant ThemeChangeHandler ([Microsoft.Win32.UserPreferenceChangedEventHandler] {
        if ($args[1].Category -in @('General', 'Accessibility', 'Color')) {
            Invoke-OnDispatcher 'Set-ThemeResources' @{ Window = $FORM }
        }
    })
[Microsoft.Win32.SystemEvents]::add_UserPreferenceChanged($ThemeChangeHandler)
$FORM.Add_Closed( { [Microsoft.Win32.SystemEvents]::remove_UserPreferenceChanged($ThemeChangeHandler) } )
