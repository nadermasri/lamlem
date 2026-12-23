import LamlemCore
import SwiftUI

/// One group, with a button for all of it and the files themselves one click away.
struct TidyGroupRow: View {
    let model: MainModel
    let tidy: Tidy
    let group: Tidy.Group
    let quickLook: (URL) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOpen = false
    @State private var isRenaming = false
    @State private var newName = ""

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(spacing: Spacing.s) {
                Image(systemName: group.kind.symbol)
                    .font(.title2)
                    .foregroundStyle(group.kind.isTrash ? AnyShapeStyle(.secondary) : AnyShapeStyle(Palette.accent))
                    .frame(width: Spacing.xl)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: group.kind.title(count: group.items.count, newName: newFolder.flatMap { tidy.newNames[$0] }))
                        .font(TypeStyle.rowTitle)
                    Text(verbatim: group.kind.detail(base: model.base))
                        .font(TypeStyle.secondary)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                if let folder = newFolder {
                    Button("Rename", systemImage: "pencil") {
                        newName = tidy.named(folder).lastPathComponent
                        isRenaming = true
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .help("Choose another name for the new folder")
                }
                Button(isOpen ? "Hide" : "Show") {
                    withAnimation(Motion.animation(Motion.standard, reduceMotion: reduceMotion)) { isOpen.toggle() }
                }
                .buttonStyle(.borderless)
                Button("Accept") { Task { await tidy.accept(group.kind, model: model) } }
                    .accessibilityHint(Text(verbatim: group.kind.title(count: group.items.count)))
            }
            if isOpen { files }
        }
        .padding(Spacing.m)
        .alert("Name the new folder", isPresented: $isRenaming) {
            TextField("Name", text: $newName)
            Button("Use this name") { if let newFolder { tidy.rename(newFolder, to: newName) } }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var files: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: Spacing.s, alignment: .top)], spacing: Spacing.s) {
            ForEach(group.items) { item in
                TidyFile(item: item, detail: item.detail(in: group.kind)) {
                    quickLook(item.id)
                } leaveOut: {
                    tidy.leaveOut(item)
                }
            }
        }
    }

    private var newFolder: URL? {
        if case .newFolder(let url) = group.kind { url } else { nil }
    }
}

private struct TidyFile: View {
    let item: Tidy.Item
    let detail: String?
    let quickLook: () -> Void
    let leaveOut: () -> Void

    var body: some View {
        Button(action: quickLook) {
            VStack(spacing: Spacing.xxs) {
                FileThumbnail(url: item.id, size: 88)
                Text(verbatim: item.id.lastPathComponent)
                    .font(TypeStyle.caption)
                    .lineLimit(2, reservesSpace: true)
                    .truncationMode(.middle)
                    .multilineTextAlignment(.center)
                if let detail {
                    Text(verbatim: detail)
                        .font(TypeStyle.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Click to look inside")
        .overlay(alignment: .topTrailing) {
            Button("Not this one", systemImage: "xmark.circle.fill", action: leaveOut)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help("Take this file out of the group")
        }
        .contextMenu {
            Button("Quick Look", action: quickLook)
            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([item.id]) }
            Divider()
            Button("Not this one", action: leaveOut)
        }
    }
}
