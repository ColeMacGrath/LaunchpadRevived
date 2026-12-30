# Xcode security settings

The shared configuration enables hardened runtime, enhanced security, pointer authentication, stack zero initialization and compiler diagnostics. Each shipping target declares the hardened process, version 2, read-only loader state, hardened heap and platform restrictions. Hardware memory tagging is in soft mode until it can be evaluated on supported hardware.

The controller needs the built-in trackpad outside App Sandbox. The inherited renderer runs inside App Sandbox. Keep the renderer free of network, automation and privileged helper entitlements. Its existing Objective-C compatibility flags remain scoped to that target. Review them as the renderer evolves.

Signing uses Xcode Automatic. Keep the team in the ignored local configuration. Never import upstream signing assets. The verification command inspects the two signed architectures, entitlement boundary and selected imports.
