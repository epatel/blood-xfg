import Foundation

/// An xfg-web that runs for one database.
@MainActor
final class Server {
    let database: URL
    /// Called if xfg-web stops without `stop`, with what it said last.
    var stopped: ((String) -> Void)?

    private var process: Process?
    private var leash: Leash?

    init(database: URL) { self.database = database }

    var processID: pid_t? { process?.processIdentifier }

    /// Starts xfg-web on a free port, and gives the address of the editor when it answers.
    func start(_ folders: Folders) async throws -> URL {
        stop()
        if !isDatabase { throw Failure(message: "This file is not an xfg database.") }
        let environment = await Tools.environment(database: database)
        var tries = 3
        while true {
            tries -= 1
            let port = try freePort()
            do {
                return try await run(port, folders, environment)
            } catch {
                // Another program can take the port before xfg-web does.
                if tries == 0 || isFree(port) { throw error }
            }
        }
    }

    /// False if the file is there and is not from SQLite. xfg-web finds the other errors.
    private var isDatabase: Bool {
        guard let file = try? FileHandle(forReadingFrom: database), let start = try? file.read(upToCount: 15) else { return true }
        return start.isEmpty || start == Data("SQLite format 3".utf8)
    }

    func stop() {
        guard let running = process else { return }
        process = nil
        running.terminationHandler = nil
        leash?.release()
        leash = nil
        if running.isRunning { running.terminate() }
    }

    private func run(_ port: UInt16, _ folders: Folders, _ environment: [String: String]) async throws -> URL {
        let web = Process(), errors = Pipe(), said = Collected()
        web.executableURL = Tools.xfgWeb
        web.arguments = [String(port)] + folders.arguments
        web.environment = environment
        web.currentDirectoryURL = database.deletingLastPathComponent()
        web.standardInput = FileHandle.nullDevice
        web.standardOutput = FileHandle.nullDevice
        web.standardError = errors
        said.read(errors)
        try web.run()
        process = web
        leash = try Leash(to: web.processIdentifier)
        let address = URL(string: "http://localhost:\(port)/")!
        do {
            try await answer(address, from: web, said)
        } catch {
            stop()
            throw error
        }
        web.terminationHandler = { [weak self] ended in
            let last = Tools.plain(said.text).split(separator: "\n").last.map(String.init) ?? ""
            Task { @MainActor in self?.ended(ended, last) }
        }
        return address
    }

    /// Waits until the editor answers. An upgrade of a large database can take some time.
    private func answer(_ address: URL, from web: Process, _ said: Collected) async throws {
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        let end = Date().addingTimeInterval(30)
        while web.isRunning && Date() < end {
            if (try? await session.data(from: address)) != nil && web.isRunning { return }
            try await Task.sleep(for: .milliseconds(40))
        }
        try await Task.sleep(for: .milliseconds(40))
        let message = Tools.plain(said.text)
        throw Failure(message: message.isEmpty ? "The editor did not start." : message)
    }

    private func ended(_ which: Process, _ message: String) {
        guard which === process else { return }
        process = nil
        leash?.release()
        leash = nil
        stopped?(message)
    }
}

/// Stops a program when this one ends, also if it crashes: then the pipe closes, and the shell that waits for it goes on.
private final class Leash {
    private let shell = Process()
    private let pipe = Pipe()

    init(to program: pid_t) throws {
        shell.executableURL = URL(fileURLWithPath: "/bin/sh")
        shell.arguments = ["-c", "read -r _; kill \"$1\"", "sh", String(program)]
        shell.standardInput = pipe
        shell.standardOutput = FileHandle.nullDevice
        shell.standardError = FileHandle.nullDevice
        try shell.run()
    }

    /// Lets go without a signal to the program, whose number can belong to another one by then.
    func release() {
        if shell.isRunning { kill(shell.processIdentifier, SIGKILL) }
    }
}

/// A port that no program uses now.
func freePort() throws -> UInt16 {
    guard let port = bound(to: 0) else { throw Failure(message: "There is no free port.") }
    return port
}

func isFree(_ port: UInt16) -> Bool { bound(to: port) != nil }

/// Takes a port for a moment, and gives its number. With 0 the system selects it.
private func bound(to port: UInt16) -> UInt16? {
    let socket = Darwin.socket(AF_INET, SOCK_STREAM, 0)
    guard socket >= 0 else { return nil }
    defer { close(socket) }
    var address = sockaddr_in()
    address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    address.sin_family = sa_family_t(AF_INET)
    address.sin_port = port.bigEndian
    address.sin_addr.s_addr = INADDR_LOOPBACK.bigEndian
    var size = socklen_t(MemoryLayout<sockaddr_in>.size)
    let done = withUnsafeMutablePointer(to: &address) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            bind(socket, $0, size) == 0 && getsockname(socket, $0, &size) == 0
        }
    }
    return done ? UInt16(bigEndian: address.sin_port) : nil
}
