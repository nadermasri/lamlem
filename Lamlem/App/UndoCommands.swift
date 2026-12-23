import SwiftUI

/// Command-Z undoes file changes, except while a rule is being edited, when it undoes typing.
struct UndoCommands: Commands {
    let model: MainModel

    var body: some Commands {
        CommandGroup(replacing: .undoRedo) {
            if model.editing != nil {
                Button("Undo") { NSApp.sendAction(Selector(("undo:")), to: nil, from: nil) }
                    .keyboardShortcut("z")
                Button("Redo") { NSApp.sendAction(Selector(("redo:")), to: nil, from: nil) }
                    .keyboardShortcut("z", modifiers: [.command, .shift])
            } else {
                Button("Undo last change") {
                    // The Clean up screen shows the files again by itself.
                    if model.isAdvancedOpen, model.selectedFolder != nil { model.sidebarSelection = .activity }
                    Task { await model.activity.undoLast() }
                }
                .keyboardShortcut("z")
                .disabled(model.activity.latestUndoable == nil || model.activity.isBusy)
            }
        }
    }
}
