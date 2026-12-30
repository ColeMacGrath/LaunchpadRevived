# Changes

## 0.1 (build 1)

First public version of this fork for Apple silicon Macs running macOS 27 or later. Launchpad appears in the Utilities category.

### Gesture and window fixes

- A second copy with the same bundle identifier exits before it can respond to the same pinch or Hot Corner.
- After closing Launchpad, lift all fingers before spreading again to show the desktop. Reversing a spread or sliding the whole hand at release is less likely to move windows by mistake.
- Mission Control and App Exposé can now hide the grid while arranging windows. Switching to another desktop closes the grid instead of carrying it across Spaces.

### Open and close the grid

- Pinch with four or five fingers on the built-in trackpad. The grid follows your fingers over a blurred view of your windows. Reverse the gesture to cancel.
- Spread to close the grid. Spread again to show the desktop, then pinch to restore your windows.
- Choose an optional Hot Corner on any display. Pause there to open the grid. Move away and return to close it.
- Keep ⌘Space and ⌥Space available for other apps.

### Icon appearance

- The grid now follows the Mac’s icon style, including Light, Dark, Auto, Clear and Tinted. Close and reopen the grid after changing styles.
- Folder previews use the same artwork as the full-size icons. Calendar keeps its live date when the style changes.
- Launchpad refreshes cached pictures without resetting folders or app positions.

### Set up Launchpad

- Choose pinch, a Hot Corner and Open at Login in the four-page setup guide. Reopen Launchpad in Finder and choose **View Guide** to revisit it.
- Reopen the app to see your current settings. Choose a Hot Corner directly on the miniature display and use the info button to review trackpad privacy.
- Check for conflicting gestures and corner assignments while settings are open. Follow the links to **More Gestures** or **Hot Corners** to change them in System Settings.
- Use the app without a Dock or menu bar icon. Reopen it in Finder to change settings or quit.

### Privacy and security

- Pinch uses a private trackpad interface and requires no Accessibility permission. See the [security notes](SECURITY.md) for compatibility and privacy limits.
- Run the grid in App Sandbox. Verify the bundled helper’s signature before launch, restrict its inherited environment and limit launch requests to applications.
