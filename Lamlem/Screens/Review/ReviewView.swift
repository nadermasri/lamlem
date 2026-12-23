import LamlemCore
import QuickLook
import SwiftUI

/// A gallery of the files already in a folder. Nothing moves until the user clicks Sort.
struct ReviewView: View {
    let model: MainModel
    let folder: WatchedFolder

    @Environment(\.dismiss) private var dismiss
    @State private var review = Review()
    @State private var isSorting = false
    @State private var newName = ""
    @State private var previewed: URL?
    @State private var lastTouched: URL?
    @FocusState private var isGalleryFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(Spacing.m)
            Divider()
            gallery
            Divider()
            ReviewBar(review: review, model: model, folder: folder)
                .padding(.horizontal, Spacing.m)
                .padding(.vertical, Spacing.s)
            Divider()
            footer
                .padding(Spacing.m)
        }
        .disabled(isSorting)
        .frame(width: 860, height: 640)
        .quickLookPreview($previewed, in: review.shown.map(\.url))
        .alert("Name the new folder", isPresented: Binding(get: { review.renaming != nil }, set: { if !$0 { review.renaming = nil } }),
               presenting: review.renaming) { folder in
            TextField("Name", text: $newName)
            Button("Use this name") { Task { await review.rename(folder, to: newName, model: model) } }
            Button("Cancel", role: .cancel) {}
        }
        .onChange(of: review.renaming) { _, folder in newName = folder?.lastPathComponent ?? "" }
        .task {
            isGalleryFocused = true
            await review.load(folder.id, from: model)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Sort “\(folder.name)” now")
                    .font(TypeStyle.title)
                    .accessibilityAddTraits(.isHeader)
                Text("Click files to select them, then press Space to look inside. Nothing changes until you click Sort.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: Spacing.xs) {
                Picker("Show", selection: $review.filter) {
                    ForEach(Review.Filter.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                TextField("Search by name", text: $review.search)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 220)
            }
        }
    }

    @ViewBuilder
    private var gallery: some View {
        let shown = review.shown
        if shown.isEmpty, !review.isChecking {
            ContentUnavailableView("No files to show", systemImage: "checkmark.circle",
                                   description: Text("There are no files here that fit."))
                .frame(maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: Spacing.s)], spacing: Spacing.s) {
                    ForEach(shown) { item in
                        ReviewCard(item: item, isSelected: review.selection.contains(item.id), base: model.base) {
                            lastTouched = item.id
                            isGalleryFocused = true
                            review.toggle(item.id)
                        } quickLook: {
                            previewed = item.id
                        } accept: {
                            Task { await review.accept([item.id], model: model) }
                        }
                        .contextMenu {
                            Button("Quick Look") { previewed = item.id }
                            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([item.url]) }
                            Divider()
                            ReviewChoices(review: review, model: model, folder: folder, urls: [item.id])
                        }
                    }
                }
                .padding(Spacing.m)
            }
            .focusable()
            .focusEffectDisabled()
            .focused($isGalleryFocused)
            .onKeyPress(.space) {
                guard let url = lastTouched ?? shown.first?.id else { return .ignored }
                previewed = previewed == nil ? url : nil
                return .handled
            }
            .frame(maxHeight: .infinity)
        }
    }

    private var footer: some View {
        HStack {
            if review.isChecking {
                ProgressView().controlSize(.small)
                Text("Checked \(review.checkedCount) of \(review.items.count)")
                    .foregroundStyle(.secondary)
            } else if review.trashCount > 0 {
                Label("\(review.trashCount) files go to the Trash. You can undo it afterwards.", systemImage: "trash")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("Sort \(review.changes.count) files") {
                isSorting = true
                Task {
                    // First, since the photos are somewhere else afterwards.
                    await model.learnFaces(review.placedPhotos, in: folder.id)
                    await model.sort(review.changes, in: folder.id)
                    model.learn(review.lessons)
                    dismiss()
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(review.changes.isEmpty)
        }
    }
}

private extension Review.Filter {
    var label: LocalizedStringKey {
        switch self {
        case .all: "All files"
        case .changing: "Will change"
        case .asking: "Needs your OK"
        case .staying: "Staying"
        }
    }
}
