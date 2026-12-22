import Observation

enum SidebarItem: Hashable {
    case folder(String)
    case activity
    case undo
}

@MainActor
@Observable
final class MainModel {
    var folders: [SampleFolder]
    var sidebarSelection: SidebarItem? {
        didSet { selectedRuleID = selectedFolder?.rules.first?.id }
    }
    var selectedRuleID: String?
    var isInspectorShown = true

    init(folders: [SampleFolder] = SampleData.folders, folderID: String = "downloads") {
        self.folders = folders
        sidebarSelection = .folder(folderID)
        selectedRuleID = folders.first { $0.id == folderID }?.rules.first?.id
    }

    var isInspectorVisible: Bool {
        get { isInspectorShown && selectedFolder != nil }
        set { if selectedFolder != nil { isInspectorShown = newValue } }
    }

    var selectedFolder: SampleFolder? {
        guard case .folder(let id) = sidebarSelection else { return nil }
        return folders.first { $0.id == id }
    }

    var selectedRule: SampleRule? {
        selectedFolder?.rules.first { $0.id == selectedRuleID }
    }

    func setRule(_ ruleID: String, isOn: Bool) {
        for folderIndex in folders.indices {
            if let ruleIndex = folders[folderIndex].rules.firstIndex(where: { $0.id == ruleID }) {
                folders[folderIndex].rules[ruleIndex].isOn = isOn
            }
        }
    }
}
