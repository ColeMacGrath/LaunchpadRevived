# Testing

Run the Launchpad scheme tests on an Apple silicon Mac. The hostless Swift Testing target compiles the production models with synthetic gestures and a fake login service. It does not start the reader or register a login item.

For hardware checks, turn off Apps and Show Desktop in Trackpad → More Gestures. Open two overlapping Finder windows. A spread that starts in the grid should leave both windows in place, even if the gesture continues after the grid disappears. Spread again with the grid closed and confirm that windows move aside on release. Pinch once to restore windows and again to open the grid. Try a cancelled gesture, a reversal and a short spread. Use the configured Show Desktop shortcut to reveal and restore the desktop. With a colorful window behind Finder, slowly pinch with four then five fingers. Reverse halfway, open fully, spread to close, switch pages, use search, open a folder, press Escape and launch an app. Repeat ordinary zoom, swipe, wake, account switching and login. Confirm Command-Space and Option-Space keep their existing actions. Check both appearances, Reduce Motion, Reduce Transparency, VoiceOver, external displays and the unavailable-trackpad state.

While spreading to close, lift one finger, replace it, and keep spreading. Windows should stay put. Lift every finger and spread again to reveal the desktop. With windows restored, try a spread followed by an immediate pinch back to the starting position, then a slight spread followed by a long downward swipe. Neither should trigger Show Desktop. Compare opening with App Exposé assigned to four fingers and to three fingers when available. Restore the original assignment.

Open the grid over two windows. Swipe into Mission Control and App Exposé separately. Check that the grid and blur hide as the windows arrange. Try cancelling a swipe, then selecting another window. Swipe to a different desktop and back. The grid should stay closed until reopened. Repeat from a full-screen app and with a folder open. Interrupt a pinch by switching Spaces with the keyboard and release on the new desktop. Confirm the grid stays closed. With separate Spaces on two displays, switch only the other display’s Space. Check two-finger paging and dragging an icon to the Dock.

Choose a free corner and pass through it quickly. Then push the pointer fully against both screen edges and hold it there. Include Top Left at the exact upper boundary. Confirm one toggle, exit and re-enter, then return the preference to Off. Repeat on an external display after wake.

Compare Release to Release on the same Mac with an equally warm catalog. Record per-process CPU time over at least 30 seconds, physical footprint and peak footprint with vmmap. Keep the controller event-driven. Recheck memory after opening the grid and letting it settle. Use Instruments before drawing conclusions about frame times or battery impact.

Before sharing, verify both signatures and architectures, inspect the archive and test a notarized export on a second Mac. Record any skipped checks.

## Setup

Open a second copy of the same Release build from another location. Confirm that the first copy keeps its grid, the second exits without starting a reader, and reopening the first copy still shows settings. Test a separate Debug identity with pinch off.

Use a fresh Debug identity to check first launch. Test Back, Set Up Later, View Guide and Done. Confirm the live indicators after following both links. No other corner should block setup. Test an unavailable preference, switching off a feature and returning while a setting changes. Repeat with the window closed, then reopened. Existing Release users should retain their choices. Do not run two trackpad readers at once.

Quit and relaunch from Finder with pinch already configured. The settings window should open immediately. At login it should stay hidden. Check the trackpad privacy popover, select a corner on the miniature display and verify that the picker agrees. Switch the corner off in the picker and check that the highlight clears. Review each status with both gestures enabled in macOS and when the chosen corner is assigned. Confirm the system links, login approval message and guide replay fit in both appearances.

## Icon appearance

Run `AgentTools/launchpad icons` on macOS 27. The standalone check uses private configuration copies to render Photos, Maps and Calendar at grid and folder sizes and compare automatic, explicit, clear and tinted appearances. No system setting is written.

With a Debug catalog, put an app in a folder. Switch Icon & widget style, then reopen the grid by pinch and from settings. Check the full grid, a folder preview, search results and Calendar. Change the tint, switch twice quickly and confirm the last style wins. Quit, change styles and relaunch with the same catalog. Layout and folder membership should persist. Verify the normal icon fallback with an older app. Restore your preferred style when done.
