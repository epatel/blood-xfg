import Foundation

/// A message for the user, from the app or from one of the programs.
struct Failure: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// The programs `xfg` and `xfg-web`, which are in the app.
enum Tools {
    nonisolated(unsafe) static var folder = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers")

    static var xfg: URL { folder.appendingPathComponent("xfg") }
    static var xfgWeb: URL { folder.appendingPathComponent("xfg-web") }

    /// Their environment. An app gets a short PATH from the Finder, and a script can need the one of the shell.
    static func environment(database: URL) async -> [String: String] {
        var all = ProcessInfo.processInfo.environment
        if let path = await shellPath.value { all["PATH"] = path }
        all["XFG_DB"] = database.path
        all["PWD"] = database.deletingLastPathComponent().path
        all["XFG"] = nil
        return all
    }

    /// Makes an empty database. `xfg init` refuses if there is a file already.
    static func create(_ database: URL) async throws { try await run(["init"], database) }

    /// Makes a database from the text in a folder. It is in a temporary folder on the same disk as `place`.
    static func importText(_ folder: URL, near place: URL) async throws -> URL {
        if !hasModel(folder) { throw Failure(message: "There is no .xfg file in “\(folder.lastPathComponent)”.") }
        let work = try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: place, create: true)
        let database = work.appendingPathComponent("new.db")
        do {
            try await create(database)
            try await run(["import", folder.path], database)
        } catch {
            try? FileManager.default.removeItem(at: work)
            throw error
        }
        return database
    }

    private static func hasModel(_ folder: URL) -> Bool {
        let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
        return files?.contains { ($0 as? URL)?.pathExtension == "xfg" } ?? false
    }

    private static func run(_ arguments: [String], _ database: URL) async throws {
        let process = Process(), said = Pipe()
        process.executableURL = xfg
        process.arguments = arguments
        process.environment = await environment(database: database)
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = said
        try process.run()
        let text = said.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        if process.terminationStatus != 0 { throw Failure(message: plain(String(decoding: text, as: UTF8.self))) }
    }

    /// A message without the name of the program before it.
    static func plain(_ said: String) -> String {
        said.split(separator: "\n").map { line in
            for name in ["xfg-web: ", "xfg: "] where line.hasPrefix(name) { return String(line.dropFirst(name.count)) }
            return String(line)
        }.joined(separator: "\n")
    }

    private static let shellPath = Task.detached { askShell() }

    /// The PATH that the user has in a terminal, or nil if the shell does not give it in some seconds.
    private static func askShell() -> String? {
        let shell = Process(), out = Pipe(), said = Collected(), mark = "xfg-path:"
        shell.executableURL = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh")
        shell.arguments = ["-l", "-i", "-c", "printf '\\n\(mark)%s\\n' \"$PATH\""]
        shell.standardInput = FileHandle.nullDevice
        shell.standardError = FileHandle.nullDevice
        shell.standardOutput = out
        said.read(out)
        guard (try? shell.run()) != nil else { return nil }
        let end = Date().addingTimeInterval(5)
        while shell.isRunning && Date() < end { usleep(20_000) }
        if shell.isRunning { kill(shell.processIdentifier, SIGKILL) }
        usleep(20_000)
        let line = said.text.split(separator: "\n").last { $0.hasPrefix(mark) }
        return line.map { String($0.dropFirst(mark.count)) }.flatMap { $0.isEmpty ? nil : $0 }
    }
}

/// What a program writes, read while it runs.
final class Collected: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()

    var text: String { lock.withLock { String(decoding: data, as: UTF8.self) } }

    func read(_ pipe: Pipe) {
        pipe.fileHandleForReading.readabilityHandler = { [self] handle in
            let more = handle.availableData
            if more.isEmpty { handle.readabilityHandler = nil } else { lock.withLock { data.append(more) } }
        }
    }
}
