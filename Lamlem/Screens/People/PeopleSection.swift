import LamlemCore
import SwiftUI

struct PeopleSection: View {
    let model: MainModel

    @State private var name = ""
    @State private var isAdding = false
    @State private var result: (used: Int, chosen: Int)?

    var body: some View {
        Section {
            ForEach(model.people.people) { person in
                LabeledContent {
                    Button("Add photos…") { addPhotos(of: person.name) }
                    Button("Remove", systemImage: "minus.circle") { model.removePerson(person) }
                        .labelStyle(.iconOnly)
                        .help("Forget \(person.name)")
                        .accessibilityLabel("Forget \(person.name)")
                } label: {
                    Text(verbatim: person.name)
                    Text("\(person.examples.count) example photos")
                }
                .disabled(isAdding)
            }
            HStack {
                TextField("Name", text: $name, prompt: Text("Name of a person"))
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addPerson)
                if isAdding {
                    ProgressView().controlSize(.small)
                } else {
                    Button("Choose photos…", action: addPerson)
                        .disabled(PeopleBook.folderName(name) == nil)
                }
            }
            if let result, result.used < result.chosen {
                Label("Used \(result.used) of \(result.chosen). The others did not show exactly one clear face.",
                      systemImage: "exclamationmark.triangle")
            }
        } header: {
            Text("Who to look for")
        } footer: {
            Text("3 to 10 different photos of each person work best, with nobody else in them.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func addPerson() {
        guard PeopleBook.folderName(name) != nil else { return }
        addPhotos(of: name)
    }

    private func addPhotos(of person: String) {
        Task {
            guard !isAdding else { return }
            let photos = await model.choosePhotos()
            guard !photos.isEmpty else { return }
            isAdding = true
            let used = await model.addPhotos(photos, ofPersonNamed: person)
            result = (used, photos.count)
            if used > 0, person == name { name = "" }
            isAdding = false
        }
    }
}
