import Foundation
import LamlemCore

extension MainModel {
    func rules(in pack: StarterPack) -> [Rule] {
        pack.rules(in: base, canReadDocuments: canReadDocuments, name: \.label)
    }

    func isOn(_ pack: StarterPack) -> Bool {
        folders.contains { isOn(pack, in: $0.id) }
    }

    func isOn(_ pack: StarterPack, in folderID: String) -> Bool {
        folders.first { $0.id == folderID }?.rules.contains { $0.pack == pack } ?? false
    }

    /// Where the pack is already on, or else where such files usually are.
    func startingFolderID(for pack: StarterPack) -> String {
        let folder = folders.first { isOn(pack, in: $0.id) }
            ?? folders.first { $0.url.lastPathComponent == pack.usualFolder }
            ?? folders.first
        return folder?.id ?? ""
    }
}
