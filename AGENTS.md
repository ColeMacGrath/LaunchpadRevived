# Launchpad maintenance

Read README.md, SECURITY.md and the relevant articles in Launchpad/Documentation.docc. Start with AgentTools/launchpad status and review staged, unstaged and untracked work. Keep private evidence under .launchpad. Do not copy local credentials or user app data into the project.

Keep changes in their owning flow. App joins flows and owns process lifetime. Models hold state, Models/Data contains values and Models/Services holds external interfaces. Put one SwiftUI view per file. Mirror each flow under LaunchpadTests. Keep the Objective-C grid separate. Make new platform exceptions small, documented and testable.

Use Swift 6, main actor isolation for UI, Swift Testing, Xcode MCP and current SDK declarations. Document non-private declarations. Keep Debug independent from Release. Use Local.xcconfig for the signing team. Keep the access and deployment boundaries in SECURITY.md. Do not add polling, tracking, privileged installers or global shortcuts.

Run AgentTools/launchpad check, analyze and docs for runtime work. Read the full logs. Compare idle CPU, physical footprint and pinch responsiveness in matched conditions. Record which hardware, input and accessibility states were tested. Update DocC and CHANGELOG.md with user-facing changes. Ask before publishing, signing into an account or sending builds anywhere.
