import Foundation

// Tests of what is below the windows: test HELPERS WORK

let arguments = CommandLine.arguments
Tools.folder = URL(fileURLWithPath: arguments[1])
// macOS has /var as a link, and paths are compared here.
let work = URL(fileURLWithPath: arguments[2]).resolvingSymlinksInPath()

func check(_ holds: Bool, _ what: String) {
    print(holds ? "ok: \(what)" : "FAILED: \(what)")
    if !holds { exit(1) }
}

func page(_ address: URL, _ path: String = "") async -> String {
    let url = path.isEmpty ? address : URL(string: path, relativeTo: address)!
    guard let (data, _) = try? await URLSession(configuration: .ephemeral).data(from: url) else { return "" }
    return String(decoding: data, as: UTF8.self)
}

func ends(_ id: pid_t) async -> Bool {
    for _ in 0..<100 {
        if kill(id, 0) != 0 { return true }
        try? await Task.sleep(for: .milliseconds(50))
    }
    return false
}

@MainActor func message(_ work: @MainActor () async throws -> Void) async -> String {
    do { try await work(); return "" } catch { return error.localizedDescription }
}

/// Starts an editor and waits, so that the test can kill this program.
@MainActor func hold(_ database: URL) async throws {
    let server = Server(database: database)
    _ = try await server.start(Folders())
    print(server.processID!)
    fflush(stdout)
    try await Task.sleep(for: .seconds(60))
}

@MainActor func test() async throws {
    let one = work.appendingPathComponent("my model.db"), two = work.appendingPathComponent("two.db")
    try await Tools.create(one)
    try await Tools.create(two)
    check(FileManager.default.fileExists(atPath: one.path), "a new database, also with a space in its name")
    check(await message { try await Tools.create(one) }.contains("already exists"), "a file that is there is not replaced")

    let first = Server(database: one), second = Server(database: two)
    let a = try await first.start(Folders()), b = try await second.start(Folders())
    let shown = await (page(a), page(b))
    check(a != b && shown.0.contains("my model.db") && shown.1.contains("two.db"), "two databases at the same time")
    check(await page(a, "generate").contains("--out"), "without folders, Generate says how to set them")

    let old = first.processID!
    let out = work.appendingPathComponent("files").path, text = work.appendingPathComponent("text").path
    let again = try await first.start(Folders(out: out, script: "", text: text))
    let generate = await page(again, "generate")
    check(generate.contains(out) && generate.contains(text), "the folders reach the editor")
    check(await ends(old), "the editor with the old folders stops")
    check(Folders(script: "x.sh").arguments.isEmpty, "a script without a folder for the files is not used")

    var said: String?
    second.stopped = { said = $0 }
    kill(second.processID!, SIGKILL)
    for _ in 0..<100 where said == nil { try await Task.sleep(for: .milliseconds(20)) }
    check(said != nil && second.processID == nil, "an editor that stops by itself is noticed")

    let last = first.processID!
    first.stopped = { _ in check(false, "stop is not an error") }
    first.stop()
    check(await ends(last), "stop stops the editor")

    let bad = work.appendingPathComponent("bad.db")
    try Data("not a database, but text".utf8).write(to: bad)
    let why = await message { _ = try await Server(database: bad).start(Folders()) }
    check(why.contains("not an xfg database"), "another file gives a message")

    let other = Process(), pipe = Pipe()
    other.executableURL = URL(fileURLWithPath: arguments[0])
    other.arguments = [arguments[1], arguments[2], one.path]
    other.standardOutput = pipe
    try other.run()
    let id = pid_t(String(decoding: pipe.fileHandleForReading.availableData, as: UTF8.self).trimmingCharacters(in: .newlines)) ?? 0
    check(id > 0 && kill(id, 0) == 0, "another program has an editor")
    kill(other.processIdentifier, SIGKILL)
    check(await ends(id), "the editor stops when the app crashes")
}

if arguments.count > 3 { try await hold(URL(fileURLWithPath: arguments[3])) } else { try await test() }
