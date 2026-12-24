import Foundation
import LamlemCore
import LamlemIntelligence
import UniformTypeIdentifiers

extension MainModel {
    /// Off until the face model can be downloaded.
    static let offersPeople = false

    /// Where the face model can be downloaded, in the browser. Lamlem itself never goes online.
    static let faceModelPage = URL(string: "https://github.com/nadermasri/lamlem/releases/tag/face-model-1")!

    func peopleRule(in folderID: String) -> Rule? {
        folders.first { $0.id == folderID }?.rules.first { $0.peopleSorting != nil }
    }

    func loadPeople(from workspace: Workspace) {
        // A damaged file is set aside, and people can be added again.
        people = (try? workspace.people.load()) ?? PeopleBook()
        faceReader = workspace.faceModel.makeReader()
    }

    /// The folder already in use, or one inside Pictures if Lamlem may use that.
    func peopleRoot(for folderID: String) -> URL? {
        if let root = peopleRule(in: folderID)?.peopleSorting?.root { return root }
        let suggested = base.appending(path: "Pictures/People", directoryHint: .isDirectory)
        return (library?.allowed ?? .all).contains(suggested) ? suggested : nil
    }

    func rule(suggestingPeopleIn root: URL, for folderID: String) -> Rule {
        var rule = peopleRule(in: folderID)
            ?? Rule(name: String(localized: "People"), conditions: [.kind(.image)], actions: [])
        rule.actions = [.sortByPerson(PeopleSorting(root: root))]
        rule.isEnabled = true
        return rule
    }

    /// Returns false when it is not the right file.
    func addFaceModel(from file: URL) async throws {
        guard let workspace else { return }
        try await workspace.faceModel.install(from: file)
        faceReader = workspace.faceModel.makeReader()
    }

    /// Uses only photos with exactly one face, since otherwise it is not clear who is meant.
    func addPhotos(_ photos: [URL], ofPersonNamed name: String) async -> Int {
        guard let faceReader else { return 0 }
        var prints: [FacePrint] = []
        for photo in photos {
            guard let faces = try? await faceReader.faces(in: photo, changed: Self.changed(photo)), faces.count == 1
            else { continue }
            prints += faces
        }
        guard !prints.isEmpty else { return 0 }
        var changed = people
        changed.add(prints, toPersonNamed: name)
        return save(changed) ? prints.count : 0
    }

    func removePerson(_ person: Person) {
        var changed = people
        changed.remove(person.id)
        _ = save(changed)
    }

    /// Photos and folders stay. Only what Lamlem knows about faces goes, and the rules that used it.
    func deleteFaceData() async {
        guard let workspace else { return }
        do {
            try workspace.people.deleteAll()
            people = PeopleBook()
            // A new reader, so the old one's memory of faces is gone too.
            faceReader = workspace.faceModel.makeReader()
            removePeopleRules()
        } catch {
            problem = .rulesNotSaved
        }
    }

    /// Photos the user put in a person's folder are new examples of that person.
    func learnFaces(_ placed: [(photo: URL, folder: URL)], in folderID: String) async {
        guard let sorting = peopleRule(in: folderID)?.peopleSorting else { return }
        for (photo, folder) in placed {
            guard let person = people.people.first(where: {
                sorting.folder(for: $0).standardizedFileURL.path == folder.standardizedFileURL.path
            }) else { continue }
            _ = await addPhotos([photo], ofPersonNamed: person.name)
        }
    }

    /// People to choose from when Lamlem does not know who it is.
    func peopleFolders(for folderID: String) -> [(name: String, url: URL)] {
        guard let sorting = peopleRule(in: folderID)?.peopleSorting else { return [] }
        return people.people.map { ($0.name, sorting.folder(for: $0)) }
    }

    func choosePhotos() async -> [URL] {
        await FolderPicker.chooseFiles([.image], many: true, message: String(localized: "Choose photos with one clear face."))
    }

    func chooseFaceModel() async -> URL? {
        await FolderPicker.chooseFiles([.data], many: false,
                                       message: String(localized: "Choose the file you downloaded: \(FaceModel.fileName)")).first
    }

    private func save(_ book: PeopleBook) -> Bool {
        do {
            try workspace?.people.save(book)
            people = book
            return true
        } catch {
            problem = .rulesNotSaved
            return false
        }
    }

    private static func changed(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
    }
}
