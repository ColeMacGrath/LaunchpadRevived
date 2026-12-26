# Launchpad Revived

![Screenshot of Launchpad Revived](Launchpad/Screenshots/Launchpad.png)

<p align="center">
  <a href="https://github.com/nfzerox/LaunchpadRevived/releases/latest/download/Launchpad.zip"><img width="250" src="Launchpad/Screenshots/download.svg" alt="Download Launchpad Revived"></a>
</p>

Bring back the familiar Launchpad experience in a standalone Mac app, built with agentic coding through static recompilation of the original macOS Launchpad implementation.

Launchpad Revived preserves authentic animations, folders, instant search, drag and drop, app uninstallation, five-finger trackpad pinch, the F4 key, and Hot Corners without disabling System Integrity Protection or modifying the system Dock.

Launchpad Revived is a community project and not affiliated with Apple. Contributions are welcome! [Join our Discord server for discussions](https://discord.gg/sSZjc9rWem).

## Frequently Asked Questions

### How do I enable the five-finger trackpad gesture or F4 key?

Right click the Launchpad icon in the menu bar and choose Settings, then turn on Five-finger pinch on trackpad or System F4 key.

### How do I open Settings if I hid the menu bar icon?

Open Launchpad and press ⌘, (Command-Comma) to bring up the Settings window.

### How do I customize the window corner radius on macOS?
To customize the window corner radius on macOS Golden Gate or macOS Tahoe, open Terminal and run the following command. This works even if System Integrity Protection is enabled.

```
defaults write -g NSConvolutionOverride1 -float 9
```

You can replace `9` with the corner radius you'd like to use. `4` matches macOS Catalina, `9` matches macOS Sequoia, `15` matches macOS Golden Gate, `0.1` makes windows square.

On macOS Tahoe, you can also customize the sidebar glass platter corner radius, or use edge-to-edge sidebar (see next section):

```
defaults write -g NSSplitViewItemGlassMinimumCornerRadius -float 6
```

To reset, open Terminal and run the following command.

```
defaults delete -g NSConvolutionOverride1
defaults delete -g NSSplitViewItemGlassMinimumCornerRadius
```

### How do I enable edge-to-edge sidebar on macOS Tahoe?
To use edge-to-edge sidebar on macOS Tahoe, open Terminal and run the following command. This works even if System Integrity Protection is enabled.

```
defaults write -g NSSplitViewItemSidebarDefaultsToFloatingAppearance -bool false
```

To reset, open Terminal and run the following command.

```
defaults delete -g NSSplitViewItemSidebarDefaultsToFloatingAppearance
```
