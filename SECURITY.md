# Security and provenance

The Swift controller is a per-user login item. It is unsandboxed because App Sandbox denied starting the built-in pad in testing. It can therefore access more than the few operations it performs. The private MultitouchSupport interface receives trackpad contacts system-wide. The bridge reduces four or five active touches to transient count, center and spread. No individual coordinates are saved or sent to the renderer. It unregisters on pause, sleep, session change and quit. Undocumented interfaces can change or stop working after a system update. Manual opening remains available.

The app requests no Accessibility, Input Monitoring, Screen Recording or administrator privileges. It has no global keyboard listener, network updater, analytics, privileged uninstaller, or mechanism to change the system Dock. It does not alter system trackpad preferences. The bundled grid is sandboxed without network entitlements. It discovers installed applications, stores layout locally and opens user-selected applications. The inherited grid also uses private APIs for some icons and system integration. It is unsuitable for the Mac App Store.

Before launching its child the controller checks the signed bundle including nested code. A private pipe carries fixed-size numeric messages. The child has no command, file path or URL input on this channel. Hardened Runtime and Enhanced Security are enabled in both apps. Hardware memory tagging uses diagnostic soft mode on compatible devices. Static analysis and signature checks cannot rule out all bugs or malicious behavior.

## Icon appearance

The sandboxed grid reads the current icon style at startup and when it opens. It uses private macOS appearance and IconServices interfaces and asks AppKit for the file icon if rendering fails. The grid stores a style identifier alongside its existing local icon cache. It never changes the Mac’s appearance or polls for style changes. The separate icon test exercises copies of appearance configurations and is excluded from both app targets.

## Setup window

While the settings or guide window is open, Launchpad observes two macOS gesture preferences and the four Dock corner actions with UserDefaults. It rechecks them on window activation. Values stay local. It does not edit these system preferences or request Accessibility, Automation or a protection override. Only two constant deep links are sent directly to the system copy of System Settings. There is no incoming URL handler. The application does not rely on distributed notifications to authorize actions.

These keys and links are undocumented. macOS may return stale or missing values. When verification is unavailable, the guide asks the user to check the displayed path. System changes made in System Settings are independent of the guide and are not reverted by closing it.

## Desktop and corners

The sandboxed grid alone handles Show Desktop. At the start of a gesture outside the grid it checks WindowManager window metadata for a display-sized layer. It checks again before a committed toggle. No window titles, pixels or lists are saved. The action is one fixed, private CoreDock notification without a payload. The grid accepts no notification as an instruction. A change to the undocumented layer numbers or action can break desktop recognition. Keep macOS Apps and Show Desktop gestures off to avoid conflicts. See [Apple’s description of window metadata](https://developer.apple.com/videos/play/wwdc2019/701/?time=930).

The inherited fallback for creating a separate background event connection was removed. The grid receives interaction through its own window. Release checks reject the legacy background event symbols and entitlements outside the intended set. These checks cannot prove the absence of vulnerabilities.

The optional corner uses a four-point square AppKit tracking area on each screen. A click-through panel only handles entry and exit, with a one-shot dwell check. No pointer history, global keyboard or mouse event monitors, timers at idle or synthetic input are needed. The feature starts disabled.

The controller checks the enclosing bundle against its signing requirement including nested code, rejects a redirected helper path, and forwards only selected environment variables. Signature checks are point-in-time checks. They cannot protect a compromised account or an already compromised operating system. The grid limits open requests to local application URLs and respects failures returned by macOS. This does not certify the applications you choose to launch. Keep Gatekeeper and normal macOS protections enabled.

## Origin and rights

LaunchpadGrid includes modified source, images and localizations from [nfzerox/LaunchpadRevived](https://github.com/nfzerox/LaunchpadRevived/tree/1.0.2). Upstream describes the grid as derived from Apple's Dock. The supplied snapshot has no general redistribution license. Verify permissions for the underlying implementation and assets before redistributing builds. Signing and notarization do not grant those rights. See [GitHub's licensing guidance](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/licensing-a-repository).

Only the grid source and resources were adapted. The upstream Bringup directory, private signing identity, custom signing phase, privileged helper, update checker, system trigger code and legacy cleanup paths are excluded. The old upstream reproduction comments refer to that separate repository.
