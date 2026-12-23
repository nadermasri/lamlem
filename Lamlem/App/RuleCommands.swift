import LamlemCore
import SwiftUI

/// Everything that can be done to a rule, reachable from the keyboard.
struct RuleCommands: Commands {
    let model: MainModel

    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New rule") {
                openWindow(id: AdvancedWindow.id)
                model.newRule()
            }
                .keyboardShortcut("n")
                .disabled(model.selectedFolder == nil || model.isShowingSheet)
            Button("Add folder") { Task { await model.addFolder() } }
                .keyboardShortcut("o")
                .disabled(model.library == nil || model.isShowingSheet)
            Button("Starter packs") {
                openWindow(id: AdvancedWindow.id)
                model.isShowingPacks = true
            }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(model.folders.isEmpty || model.isShowingSheet)
        }
        CommandGroup(replacing: .help) {
            Button("Welcome to Lamlem") { model.isShowingWelcome = true }
                .disabled(model.isShowingSheet)
        }
        CommandMenu("Rule") {
            let rule = model.isShowingSheet || !model.isAdvancedOpen ? nil : model.selectedRule
            Group {
                Button("Edit rule") { if let rule { model.edit(rule) } }
                    .keyboardShortcut("e")
                Button("Dry run") { model.dryRun = rule }
                    .keyboardShortcut("d")
                Divider()
                Button("Move up") { if let rule { model.move(rule, by: -1) } }
                    .keyboardShortcut(.upArrow, modifiers: [.command, .option])
                    .disabled(rule.map { !model.canMove($0, by: -1) } ?? true)
                Button("Move down") { if let rule { model.move(rule, by: 1) } }
                    .keyboardShortcut(.downArrow, modifiers: [.command, .option])
                    .disabled(rule.map { !model.canMove($0, by: 1) } ?? true)
                Divider()
                Button("Delete rule") { model.deleting = rule }
            }
            .disabled(rule == nil)
        }
    }
}
