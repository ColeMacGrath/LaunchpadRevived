# ``Launchpad_Grid``

The sandboxed Objective-C renderer draws the grid, discovers applications and stores its layout in the local container.

## Lifetime

Launchpad starts the helper as a child process. It receives numeric messages on standard input. Each complete packet represents a phase, direction, bounded progress and monotonic timestamp, or a manual display request. End of file closes the helper.

## Rendering

The window hosts the grid layer above an active visual effect. Progress controls the material and icons together. Display P3 icons use four bytes per pixel. Cost-based caches can evict unused images while the grid is hidden.

## Security

Keep trackpad access and login management in the parent. The renderer has no network entitlement. Avoid running any original upstream installer or signing step. Read SECURITY.md at the project root for provenance.
