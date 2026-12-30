<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Launchpad/Documentation.docc/Resources/Readme/horizon~dark.svg">
  <img src="Launchpad/Documentation.docc/Resources/Readme/horizon.svg" width="100%" alt="Launchpad Revived. Your apps, one pinch away.">
</picture>

<p align="center">
  <br>
  <a href="#build-with-xcode"><picture><source media="(prefers-color-scheme: dark)" srcset="Launchpad/Documentation.docc/Resources/Readme/build~dark.svg"><img src="Launchpad/Documentation.docc/Resources/Readme/build.svg" height="46" alt="Build with Xcode"></picture></a>
  <br><br>
  <b>Apple silicon · macOS 27 or later · Xcode 27.3 or later</b>
  <br><br>
  <a href="#open-your-grid">Gestures</a> &nbsp;·&nbsp;
  <a href="#set-up-your-mac">Setup</a> &nbsp;·&nbsp;
  <a href="#what-runs-in-the-background">Privacy</a> &nbsp;·&nbsp;
  <a href="#build-with-xcode">Build</a> &nbsp;·&nbsp;
  <a href="#troubleshooting">Help</a> &nbsp;·&nbsp;
  <a href="CHANGELOG.md">Changes</a>
  <br><br>
</p>

**Launchpad Revived** brings back the full-screen app grid as a standalone Mac app. Pinch slowly and the grid follows your fingers. Change your mind halfway through and reverse the gesture. Type to find an app, browse your folders, or press <kbd>Esc</kbd> to return to work.

This fork pairs the grid from [nfzerox/LaunchpadRevived](https://github.com/nfzerox/LaunchpadRevived/tree/1.0.2) with a new Swift controller and a native setup guide. It leaves the system Dock in place and keeps <kbd>⌘</kbd> <kbd>Space</kbd> and <kbd>⌥</kbd> <kbd>Space</kbd> available.

## Open your grid

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Launchpad/Documentation.docc/Resources/Readme/gestures~dark.svg">
  <img src="Launchpad/Documentation.docc/Resources/Readme/gestures.svg" width="100%" alt="Pinch four or five fingers together to open the grid. Spread to close it. You can also pause in a Hot Corner.">
</picture>
</p>

**One spread closes the grid. A second shows the desktop.** Launchpad decides what the gesture means when it starts, so your windows stay put even if your fingers keep moving after the grid disappears.

| What you see | Pinch inward | Spread outward |
| --- | --- | --- |
| Your windows | Open Launchpad | Show the desktop on release |
| Launchpad | Keep the grid open | Close Launchpad |
| Your desktop with windows pushed aside | Restore the windows | Keep the desktop visible |

Prefer a mouse? Choose a **Hot Corner**. Rest the pointer there for a moment to open the grid. Move away and return to close it. The same corner works on each display, even with pinch switched off.

### Match your Mac’s icons

Choose **System Settings → Appearance → Icon & widget style**. The grid checks the resolved style when you open it, including automatic changes between Light and Dark. Clear and Tinted use the artwork macOS provides. After changing styles, reopen the grid and give it a moment to refresh the icons. Some apps may fall back to their usual artwork.

## Set up your Mac

Open **Launchpad.app** in Finder. The first-run guide lets you choose pinch, a Hot Corner, both, or neither. Choose **Done** to apply your choices or **Set Up Later** to go straight to settings.

<table>
  <tr>
    <td width="50%" valign="top">
      <b>Built-in trackpad</b><br><br>
      Turn on <b>Pinch to open Launchpad</b>. If the guide finds a conflict, choose <b>More Gestures…</b> and turn off <b>Apps</b> and <b>Show Desktop</b> in macOS. Leave two-finger zoom on.<br><br>
      Use your thumb and three or four fingers.
    </td>
    <td width="50%" valign="top">
      <b>Hot Corner</b><br><br>
      Click a corner on the display in the guide. If macOS already uses it, pick another or choose <b>Hot Corners…</b> and set just that corner to <b>–</b> in macOS.<br><br>
      The other three assignments can stay as they are.
    </td>
  </tr>
</table>

Launchpad checks the settings while its window is open. If a value is unavailable, the guide shows where to check it manually. You make the changes in System Settings.

**Open at login** is optional. Launchpad has no menu bar or Dock icon. Reopen it in Finder to change a corner on the miniature display, review trackpad privacy, or choose **View Guide**, **Show Launchpad**, or **Quit Launchpad**. Existing users keep their settings when upgrading.

## What runs in the background

| Component | What it does |
| --- | --- |
| [Swift controller](Launchpad/App) | Manages login, setup and the optional input methods. It runs outside App Sandbox because the built-in trackpad interface requires it on the tested Mac. |
| [Gesture recognizer](Launchpad/Gestures/Models) | Reduces four or five contacts to a count, center and spread. Individual touch positions stay in memory and are discarded after recognition. |
| [Grid](LaunchpadGrid/src) | A sandboxed Objective-C process handles layout, search, folders, blur and app launching. It receives numeric gesture progress through a private pipe and has no network entitlements. |

The app requests no Accessibility, Input Monitoring, Screen Recording, or System & App Protection Override access. It includes no analytics, network updater or privileged installer.

> [!IMPORTANT]
> Pinch uses Apple’s private MultitouchSupport framework. Desktop detection, some grid features and the System Settings links also depend on undocumented behavior. An OS update can break them. The trackpad reader sees contacts system-wide while enabled. Read the [security notes](SECURITY.md) before running a build.

## Build with Xcode

Use an Apple silicon Mac with macOS 27 or later and Xcode 27.3 or later. This fork builds from source without third-party package downloads. You need your own Apple Development signing identity.

```sh
git clone https://github.com/ColeMacGrath/LaunchpadRevived.git
cd LaunchpadRevived
```

1. In Xcode, add your account under **Settings → Accounts**. Check **Manage Certificates** for an Apple Development certificate.
2. In the repository root, create `Local.xcconfig` with the two lines below. Replace both sample values with your own team ID and unique bundle identifier. Git ignores this file.
3. Open **Launchpad.xcodeproj**, select the **Launchpad** scheme and **My Mac**, then choose **Product → Run**.

```xcconfig
DEVELOPMENT_TEAM = YOURTEAMID
LAUNCHPAD_BUNDLE_ID = com.example.mylaunchpad
```

Quit the current copy before testing a new build. A second copy with the same bundle identifier exits before starting another reader. Debug uses a separate name and preferences. **Enable pinch in only one running copy.** Disable the old copy’s login item before switching to a build with a different bundle identifier.

<details>
<summary><b>Test, analyze and archive</b></summary>

Run these commands from the repository root. Each step stays local.

```sh
AgentTools/launchpad check
AgentTools/launchpad icons
AgentTools/launchpad analyze
AgentTools/launchpad docs
AgentTools/launchpad archive
```

The checks cover gesture reversals, invalid input, exact display edges, setup conflicts and login status. The release verifier inspects signatures, architectures and entitlements. The [hardware checklist](Launchpad/Documentation.docc/Essentials/Testing.md) covers the gestures a unit test cannot reproduce.

For a local archive, choose **Any Mac → Product → Archive**. The archive contains one app with its grid inside. A development signature is for development. For direct distribution, first establish redistribution rights, then use Developer ID signing and [Apple’s notarization workflow](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

```sh
AgentTools/launchpad distribution-check "/path/to/Launchpad.app"
```

</details>

## Troubleshooting

<details>
<summary><b>Pinching shows all windows for one app</b></summary>

macOS can recognize a downward four-finger swipe as App Exposé while you pinch. In **System Settings → Trackpad → More Gestures**, change **App Exposé** to a three-finger swipe if available, or turn that swipe off. Launchpad leaves these settings alone.

</details>

<details>
<summary><b>Pinching also opens Apps, or closing the grid moves my windows</b></summary>

In **System Settings → Trackpad → More Gestures**, turn off both **Apps** and **Show Desktop**. Return to Launchpad settings to refresh the indicators. If you prefer Apple’s gestures, disable pinch in Launchpad and use a Hot Corner instead.

</details>

<details>
<summary><b>I can’t find Launchpad after opening it</b></summary>

Reopen **Launchpad.app** in Finder. Use **Show Launchpad** to test the grid without any gestures. If it opens, check the input settings. An external trackpad alone cannot drive this build’s pinch recognizer.

</details>

<details>
<summary><b>A corner does nothing or runs two actions</b></summary>

Check **System Settings → Desktop & Dock → Hot Corners**. Free the chosen corner, then move away from the edge and return. Hold the pointer still for a moment. Dragging an item through the corner won’t open the grid.

</details>

<details>
<summary><b>How do I remove it?</b></summary>

Reopen the app in Finder, disable **Open at login** and pinch, select **Off** for Hot Corner, then choose **Quit Launchpad**. Move the app to the Trash. Restore any gestures or corner actions you changed in System Settings.

</details>

## Origins and rights

This fork adapts [Launchpad Revived 1.0.2](https://github.com/nfzerox/LaunchpadRevived/tree/1.0.2). The upstream authors describe their work as based on an earlier version of Apple’s Dock. The grid retains upstream source, resources and localizations. This independent project is unaffiliated with Apple.

The upstream snapshot does not include a general redistribution license. This fork grants no additional rights to the inherited code or artwork. See [provenance and limitations](SECURITY.md#origin-and-rights).

[Architecture](Launchpad/Documentation.docc/Essentials/Architecture.md) · [Gestures](Launchpad/Documentation.docc/Flows/GesturesFlow.md) · [Setup](Launchpad/Documentation.docc/Flows/SettingsFlow.md) · [Release notes](CHANGELOG.md)
