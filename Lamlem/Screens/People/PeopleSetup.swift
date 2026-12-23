import LamlemCore
import LamlemIntelligence
import SwiftUI

/// Names people, so Lamlem can suggest a folder for photos of them.
struct PeopleSetup: View {
    let model: MainModel
    let folder: WatchedFolder

    @Environment(\.dismiss) private var dismiss
    @State private var root: URL?
    @State private var isDeleting = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Label("People", systemImage: "person.crop.square")
                    .font(TypeStyle.title)
                    .accessibilityAddTraits(.isHeader)
                Text("Name a person and Lamlem suggests their folder for new photos of them in “\(folder.name)”. Nothing moves until you accept.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Spacing.l)
            Divider()
            Form {
                if model.faceReader == nil {
                    FaceModelSection(model: model)
                } else {
                    PeopleSection(model: model)
                    folderSection
                }
                privacy
            }
            .formStyle(.grouped)
            Divider()
            footer
                .padding(Spacing.m)
        }
        .frame(width: 560, height: 600)
        .onAppear { root = model.peopleRoot(for: folder.id) }
        .confirmationDialog("Delete all face data?", isPresented: $isDeleting) {
            Button("Delete face data", role: .destructive) { Task { await model.deleteFaceData() } }
        } message: {
            Text("Lamlem forgets everyone you named and stops suggesting people. Your photos and folders stay. This can't be undone.")
        }
    }

    private var folderSection: some View {
        Section {
            LabeledContent {
                Button("Choose…") {
                    Task { if let url = await model.chooseDestination() { root = url } }
                }
                .disabled(model.library == nil)
            } label: {
                if let root {
                    Label { Text(verbatim: Destination.path(of: root, in: model.base)) } icon: { Image(systemName: "folder") }
                } else {
                    Text("Choose a folder, such as Pictures")
                }
            }
        } header: {
            Text("Where their photos go")
        } footer: {
            Text("Each person gets a folder in it, made when you accept the first photo.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var privacy: some View {
        Section {
            Label("Photos and face data stay on this Mac.", systemImage: "lock")
            Label("Photos you accept help Lamlem recognize that person.", systemImage: "checkmark.circle")
            if !model.people.people.isEmpty {
                Button("Delete all face data…", role: .destructive) { isDeleting = true }
            }
        } header: {
            Text("Privacy")
        } footer: {
            Text("Only add people who are okay with it. Lamlem can be wrong, above all with relatives, side views and old photos.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("Turn on") {
                guard let root else { return }
                if model.savePlacing(model.rule(suggestingPeopleIn: root, for: folder.id), in: folder.id) { dismiss() }
            }
            .keyboardShortcut(.defaultAction)
            .disabled(root == nil || model.faceReader == nil || model.people.people.isEmpty)
        }
    }
}
