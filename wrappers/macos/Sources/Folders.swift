import Foundation

/// Where "Generate" writes the files of one database. An empty text is a folder that is not set.
struct Folders: Equatable {
    var out = ""
    var script = ""
    var text = ""

    /// What xfg-web gets for them. It refuses a script without a folder for the files.
    var arguments: [String] {
        var list: [String] = []
        if !out.isEmpty {
            list += ["--out", out]
            if !script.isEmpty { list += ["--script", script] }
        }
        if !text.isEmpty { list += ["--text", text] }
        return list
    }
}

/// The folders of each database, by its path, in the settings of the app.
enum FolderStore {
    private static let key = "folders"

    static func folders(of database: URL) -> Folders {
        let all = UserDefaults.standard.dictionary(forKey: key) as? [String: [String: String]] ?? [:]
        let one = all[database.path] ?? [:]
        return Folders(out: one["out"] ?? "", script: one["script"] ?? "", text: one["text"] ?? "")
    }

    static func save(_ folders: Folders, of database: URL) {
        var all = UserDefaults.standard.dictionary(forKey: key) ?? [:]
        let one = ["out": folders.out, "script": folders.script, "text": folders.text].filter { !$0.value.isEmpty }
        all[database.path] = one.isEmpty ? nil : one
        UserDefaults.standard.set(all, forKey: key)
    }
}
