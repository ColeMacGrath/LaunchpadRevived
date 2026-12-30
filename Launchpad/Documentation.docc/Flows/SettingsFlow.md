# Settings

Opening Launchpad in Finder shows the guide on a fresh installation and the illustrated settings window on subsequent launches. A login launch starts quietly. Both views share one window and reuse the same SwiftUI artwork. The controls apply immediately in settings.

Select a corner directly on the miniature display or use the Hot Corner picker. Both edit the same selection. The trackpad illustration stays still in settings. The guide demonstrates one pinch and respects Reduce Motion. The info button explains how the reader handles touches. Each active feature shows its own status and a link to the relevant system settings if needed.

The model reads the current registration from Service Management and refreshes it when the window reopens. Denied requests leave the switch off. Only the main application registers at login.

Pinch is a separate local preference. A new Mac starts with a setup window. The controller can close its grid and release the trackpad without changing the login item.

Hot Corner defaults to Off. Each display gets a click-through four-point tracking area for the selected corner. The corner includes the exact display edges at setup and at the end of a hover. A 140 ms dwell toggles the grid once until the pointer leaves. A display change rebuilds the regions. Sleep, session changes, disabling and quit remove them. There is no global mouse monitor.

## Setup guide

The first launch presents four pages. Existing users reopen settings in Finder and choose View Guide. The guide keeps a draft until Done. Set Up Later and the window close button both discard the draft and dismiss automatic setup. View Guide stays available in settings. Changes made in System Settings apply independently.

The controller observes six keys while the window is open. It reads current values again on activation and before applying the draft. A missing value requires a manual check for the relevant feature. Known conflicts stay visible until resolved or the user opts out. The two links target More Gestures and Hot Corners in the system copy of System Settings. The controller removes observation when the window closes.
