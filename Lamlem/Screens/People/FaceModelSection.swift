import LamlemIntelligence
import SwiftUI

/// The face model is a separate download, so people who do not use it do not have to have it.
struct FaceModelSection: View {
    let model: MainModel

    @Environment(\.openURL) private var openURL
    @State private var isAdding = false
    @State private var isWrongFile = false

    var body: some View {
        Section {
            LabeledContent("1. Download the face model (59 MB)") {
                Button("Open in browser") { openURL(MainModel.faceModelPage) }
            }
            LabeledContent("2. Add the file you downloaded") {
                if isAdding {
                    ProgressView().controlSize(.small)
                } else {
                    Button("Choose file…", action: add)
                }
            }
            if isWrongFile {
                Label("This is not the right file, or the download is damaged. Try downloading it again.",
                      systemImage: "exclamationmark.triangle")
            }
        } header: {
            Text("To get started")
        } footer: {
            Text("Lamlem never goes online for this, so your browser does the download. The model is AuraFace by fal, under the Apache 2.0 license.")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func add() {
        Task {
            guard let file = await model.chooseFaceModel() else { return }
            isAdding = true
            isWrongFile = false
            do { try await model.addFaceModel(from: file) } catch { isWrongFile = true }
            isAdding = false
        }
    }
}
