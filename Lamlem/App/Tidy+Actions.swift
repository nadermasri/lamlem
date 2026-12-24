import Foundation
import LamlemCore

extension Tidy {
    /// Copies go first, while their originals are still where they were found.
    func acceptAll(model: MainModel) async {
        let kinds = groups.map(\.kind)
        for kind in kinds.filter({ $0 == .copies }) + kinds.filter({ $0 != .copies }) {
            await accept(kind, model: model)
        }
    }

    func accept(_ kind: TidyKind, model: MainModel) async {
        guard !isWorking, let group = groups.first(where: { $0.kind == kind }) else { return }
        isWorking = true
        defer { isWorking = false }
        switch kind {
        case .newFolder(let folder):
            await move(group.items, to: named(folder), model: model)
        case .copies:
            var safe: [FilePlan] = []
            for item in group.items {
                guard let original = item.original.flatMap(location), let plan = item.plan,
                      await Self.isStillCopy(item.id, of: original)
                else {
                    update(item.id) { $0.original = nil; $0.state = .checking }
                    continue
                }
                safe.append(plan)
            }
            await carryOut(safe, as: kind, model: model)
        default:
            await carryOut(group.items.compactMap(\.plan), as: kind, model: model)
        }
    }

    /// The user's answer for files Lamlem was not sure about. Only the one they looked at is an example for later.
    func move(_ item: Item, with others: [Item], to folder: URL, model: MainModel) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        model.usedFolder(folder)
        if item.isAboutPeople {
            // First, since the photo is somewhere else afterwards.
            await model.learnFaces([(item.id, folder)], in: folderID)
        } else {
            model.learn([(item.plan?.about ?? item.file.baseName, folder)])
        }
        await carryOut(await plans(for: [item] + others, .move(to: folder), model), as: .folder(folder), model: model)
    }

    func trash(_ items: [Item], model: MainModel) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        await carryOut(await plans(for: items, .moveToTrash, model), as: .trash, model: model)
    }

    func keep(_ items: [Item], model: MainModel) {
        guard model.keep(items.map(\.id)) else { return }
        for item in items { update(item.id) { $0.state = .settled } }
    }

    /// Takes a file out of its group. It becomes a question instead.
    func leaveOut(_ item: Item) {
        update(item.id) {
            $0.state = .asking($0.plan)
            $0.isLeftOut = true
            $0.original = nil
        }
    }

    func skip(_ item: Item) {
        skipped.removeAll { $0 == item.id }
        skipped.append(item.id)
        askedAbout = nil
    }

    func named(_ folder: URL) -> URL {
        guard let name = newNames[folder] else { return folder }
        return folder.deletingLastPathComponent().appending(path: name, directoryHint: .isDirectory)
    }

    func rename(_ folder: URL, to name: String) {
        var name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacing("/", with: "-").replacing(":", with: "-")
        while name.hasPrefix(".") { name.removeFirst() }
        guard !name.isEmpty, name.utf8.count <= 200 else { return }
        newNames[folder] = name
    }

    private func move(_ items: [Item], to folder: URL, model: MainModel) async {
        model.usedFolder(folder)
        model.learn(items.map { ($0.plan?.about ?? $0.file.baseName, folder) })
        await carryOut(await plans(for: items, .move(to: folder), model), as: .folder(folder), model: model)
    }

    private func plans(for items: [Item], _ action: LamlemCore.Action, _ model: MainModel) async -> [FilePlan] {
        var plans: [FilePlan] = []
        for item in items {
            // The file as it was when the user saw it, so one that was replaced since is left alone.
            if var plan = await model.plan(item.id, choosing: action) {
                plan.identity = item.identity
                plans.append(plan)
            }
        }
        return plans
    }

    private func carryOut(_ plans: [FilePlan], as kind: TidyKind, model: MainModel) async {
        guard !plans.isEmpty else { return model.activity.filesArrived() }
        guard let report = await model.sort(plans, in: folderID) else {
            // Something changed since, so look again.
            for plan in plans { update(plan.file) { $0.state = .checking } }
            return model.activity.filesArrived()
        }
        var moved: Set<URL> = []
        for item in report.items where item.result == .done {
            moved.insert(item.file)
            locations[item.file] = kind.isTrash ? nil : item.finalURL
        }
        items.removeAll { moved.contains($0.id) && FileIdentity.of($0.id) == nil }
        if askedAbout.map(moved.contains) ?? false { askedAbout = nil }
        done.insert(Done(id: report.runID, kind: kind, count: moved.count, failures: report.items.count - moved.count), at: 0)
    }

    @concurrent
    private nonisolated static func isStillCopy(_ copy: URL, of original: URL) async -> Bool {
        CopyFinder.isStillCopy(copy, of: original)
    }
}

extension Tidy.Item {
    var isWorthAsking: Bool { suggestion != nil || isLeftOut || isFamiliar || isAboutPeople }

    /// Shows someone, so the user decides.
    var isAboutPeople: Bool {
        guard case .held(_, let reason) = plan?.outcome else { return false }
        return switch reason {
        case .suggestsPerson, .severalPeople, .unknownPerson: true
        default: false
        }
    }
}

extension TidyKind {
    var isTrash: Bool {
        switch self {
        case .copies, .installers, .trash: true
        default: false
        }
    }
}
