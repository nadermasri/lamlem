import Foundation
import LamlemCore
import LamlemIntelligence

/// Everything that reads and changes files, tied to one place for the app's own records.
struct Workspace {
    /// Paths in rules are shown and typed relative to this folder.
    let base: URL
    let isSample: Bool
    let log: ActionLog
    let undoer: Undoer
    let executor: Executor
    let trash: any Trashing
    let store: RuleStore
    let classifier: (any DocumentClassifying)?
    let chooser: (any FolderChoosing)?
    let learned: LearnedChoicesStore
    let kept: KeptFilesStore
    let people: PeopleStore
    let faceModel: FaceModel

    init(base: URL, isSample: Bool, log: URL, rules: URL, trash: any Trashing) throws {
        self.base = base
        self.isSample = isSample
        self.trash = trash
        self.log = try ActionLog(url: log)
        undoer = Undoer(log: self.log, trash: trash)
        executor = Executor(log: self.log, trash: trash)
        store = RuleStore(url: rules)
        classifier = Intelligence.makeClassifier().map(CachingClassifier.init)
        chooser = Intelligence.makeFolderChooser().map(CachingFolderChooser.init)
        learned = LearnedChoicesStore(url: rules.deletingLastPathComponent().appending(path: "learned.json"))
        kept = KeptFilesStore(url: rules.deletingLastPathComponent().appending(path: "kept.json"))
        people = PeopleStore(url: rules.deletingLastPathComponent().appending(path: "people.json"))
        faceModel = FaceModel(folder: rules.deletingLastPathComponent()
            .appending(path: "Face model", directoryHint: .isDirectory))
    }

    /// Works on the user's own folders.
    static func real() throws -> Workspace {
        let support = try supportFolder()
        return try Workspace(
            base: realHome, isSample: false, log: support.appending(path: "activity.jsonl"),
            rules: support.appending(path: "folder-rules.json"), trash: SystemTrash())
    }

    static func supportFolder() throws -> URL {
        try FileManager.default
            .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appending(path: "Lamlem", directoryHint: .isDirectory)
    }

    /// In the sandbox, the usual calls return the app's container instead.
    private static var realHome: URL {
        guard let path = getpwuid(getuid())?.pointee.pw_dir else { return URL(filePath: "/Users") }
        return URL(filePath: String(cString: path), directoryHint: .isDirectory)
    }
}
