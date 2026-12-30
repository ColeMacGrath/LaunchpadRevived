import Darwin
import Foundation
import QuartzCore
import Security

/// Owns the sandboxed renderer and one anonymous, nonblocking pipe. The child exits on EOF.
final class Grid {
    private var child: Process?
    private var writer: FileHandle?
    var stopped: (() -> Void)?

    /// Verifies the enclosing signature including nested code before starting the fixed helper.
    func start() throws {
        guard child?.isRunning != true else { return }
        let root = Bundle.main.bundleURL
        let binary = root.appending(path: "Contents/Helpers/Launchpad Grid.app/Contents/MacOS/Launchpad Grid")
        // Bind the bundle on disk to the running controller, even if it was replaced after login.
        var running: SecCode?
        var snapshot: SecStaticCode?
        var requirement: SecRequirement?
        var code: SecStaticCode?
        guard binary.resolvingSymlinksInPath().path == binary.path,
            unsafe SecCodeCopySelf([], &running) == errSecSuccess, let running,
            unsafe SecCodeCopyStaticCode(running, [], &snapshot) == errSecSuccess, let snapshot,
            unsafe SecCodeCopyDesignatedRequirement(snapshot, [], &requirement) == errSecSuccess, let requirement,
            unsafe SecStaticCodeCreateWithPath(root as CFURL, [], &code) == errSecSuccess,
            let code,
            SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSCheckNestedCode | kSecCSStrictValidate), requirement)
                == errSecSuccess
        else { throw CocoaError(.executableLoad) }
        let process = Process()
        let input = Pipe()
        process.executableURL = binary
        process.standardInput = input
        // Do not forward the parent environment (including developer tokens) into the grid.
        let allowed = ["HOME", "USER", "LOGNAME", "LANG", "TMPDIR", "__CF_USER_TEXT_ENCODING"]
        process.environment = ProcessInfo.processInfo.environment.filter { allowed.contains($0.key) }
        process.terminationHandler = { [weak self] process in
            Task { @MainActor in
                guard let self, self.child === process else { return }
                self.stop()
                self.stopped?()
            }
        }
        let handle = input.fileHandleForWriting
        let descriptor = handle.fileDescriptor
        guard fcntl(descriptor, F_SETFL, O_NONBLOCK) == 0, fcntl(descriptor, F_SETNOSIGPIPE, 1) == 0 else {
            throw CocoaError(.fileWriteUnknown)
        }
        try process.run()
        child = process
        writer = handle
    }

    /// A single write is smaller than PIPE_BUF. A stalled renderer never blocks trackpad handling.
    func send(_ pinch: Pinch?) {
        guard let writer, pinch?.progress.isFinite != false else { return }
        let tag: UInt32 = pinch.map { $0.phase.rawValue * 2 + ($0.closing ? 1 : 0) } ?? 8
        let magnitude = UInt32((min(1, max(0, pinch?.progress ?? 0)) * 100_000).rounded())
        let tick = UInt64(CACurrentMediaTime() * 1_000_000)
        let bytes = [UInt64(tag) | UInt64(magnitude) << 32, tick]
        let packet = bytes.withUnsafeBytes { unsafe Data($0) }
        try? writer.write(contentsOf: packet)
    }

    /// Closing the stream asks the renderer to invalidate the grid and exit.
    func stop() {
        try? writer?.close()
        writer = nil
        child = nil
    }
}
