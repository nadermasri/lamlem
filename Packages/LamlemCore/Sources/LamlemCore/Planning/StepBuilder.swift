import Foundation

struct StepBuilder {
    let file: FileInfo
    let content: FileContent
    let timeZone: TimeZone
    let allowed: AllowedFolders
    let folders: FolderIndex
    let smart: SmartFiler?
    let people: PeopleFinder?
    let isPreview: Bool

    func steps(for actions: [Action], reservations: inout Reservations) async throws(HoldError) -> [PlannedStep] {
        guard !actions.isEmpty else { throw HoldError(reason: .invalidRule) }
        // Nothing can happen to a file after it is in the Trash.
        if let trash = actions.firstIndex(of: .moveToTrash), trash != actions.count - 1 {
            throw HoldError(reason: .invalidRule)
        }

        var current = file.url
        var steps: [PlannedStep] = []
        for action in actions {
            switch action {
            case .move(let folder):
                let target = try destination(in: folder, for: current, reservations: &reservations)
                if target != current {
                    steps.append(.move(from: current, to: target))
                    current = target
                }
            case .file(let system):
                let target = try destination(in: try await place(in: system), for: current, reservations: &reservations)
                if target != current {
                    steps.append(.move(from: current, to: target))
                    current = target
                }
            case .sortByContent(let sorting):
                let folder = try await place(byContent: sorting)
                let target = try destination(in: folder, for: current, reservations: &reservations)
                if target != current {
                    steps.append(.move(from: current, to: target))
                    current = target
                }
            case .sortByPerson(let sorting):
                throw HoldError(reason: await question(aboutPeople: sorting))
            case .copy(let folder):
                let target = try destination(in: folder, for: current, reservations: &reservations)
                if target != current {
                    steps.append(.copy(from: current, to: target))
                }
            case .rename(let template):
                let target = try await renamed(current, template: template, reservations: &reservations)
                if target != current {
                    steps.append(.rename(from: current, to: target))
                    current = target
                }
            case .addTags(let tags):
                steps.append(.addTags(tags, to: current))
            case .moveToTrash:
                steps.append(.moveToTrash(current))
            }
        }
        return steps
    }

    private func place(in system: FilingSystem) async throws(HoldError) -> URL {
        guard system.isComplete else { throw HoldError(reason: .invalidRule) }
        guard allowed.contains(system.root) else { throw HoldError(reason: .folderNotAllowed(system.root)) }
        let filer = Filer(system: system, tree: await folders.tree(of: system.root))
        let name = file.baseName
        let text = file.kind == .pdf ? (try? await content.text()) ?? "" : ""
        var place = filer.place(name: name, text: text, type: nil)
        // Asking the model is slow, so only when the name and title leave it open.
        // With only a line or two to read, its answer would be a guess.
        if case .unsure = place, text.count >= 200, let insight = try? await content.insight() {
            place = filer.place(name: name, text: text, type: insight.type)
        }
        switch place {
        case .folder(let url): return url
        case .unsure(let subject): throw HoldError(reason: .needsFolder(subject: subject))
        case .none: throw HoldError(reason: .noPlace)
        }
    }

    /// Adds " 2", " 3" and so on until the name is free. Existing files are never replaced.
    private func destination(
        in folder: URL, for source: URL, reservations: inout Reservations
    ) throws(HoldError) -> URL {
        guard folder.isFileURL else { throw HoldError(reason: .invalidRule) }
        if folder.standardizedFileURL.path == source.deletingLastPathComponent().standardizedFileURL.path {
            return source
        }
        guard allowed.contains(folder) else { throw HoldError(reason: .folderNotAllowed(folder)) }
        let base = source.deletingPathExtension().lastPathComponent
        let ext = source.pathExtension
        var target = FileNaming.url(in: folder, base: base, fileExtension: ext)
        var number = 2
        while !reservations.isFree(target, replacing: source) {
            target = FileNaming.url(in: folder, base: "\(base) \(number)", fileExtension: ext)
            number += 1
        }
        reservations.claim(target)
        return target
    }

    private func renamed(
        _ source: URL, template text: String, reservations: inout Reservations
    ) async throws(HoldError) -> URL {
        let template = RenameTemplate(template: text, timeZone: timeZone)
        guard template.isValid else { throw HoldError(reason: .invalidRule) }

        var insight: DocumentInsight?
        if file.kind == .pdf, template.usesVendor {
            insight = try await content.insight()
        } else if file.kind == .pdf, template.usesDate {
            // The date falls back to when the file arrived, so missing intelligence is not a problem here.
            insight = try? await content.insight()
        }

        let folder = source.deletingLastPathComponent()
        var values = RenameTemplate.Values(
            name: source.deletingPathExtension().lastPathComponent,
            date: insight?.date ?? file.added,
            vendor: insight?.vendor,
            counter: 1
        )
        var number = 2
        while true {
            var base = try template.render(values)
            if !template.usesCounter, number > 2 { base += " \(number - 1)" }
            let target = FileNaming.url(in: folder, base: base, fileExtension: source.pathExtension)
            if reservations.isFree(target, replacing: source) {
                reservations.claim(target)
                return target
            }
            if template.usesCounter { values.counter += 1 }
            number += 1
        }
    }
}
