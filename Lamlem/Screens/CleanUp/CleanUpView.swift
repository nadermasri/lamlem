import LamlemCore
import QuickLook
import SwiftUI

struct CleanUpView: View {
    /// Anything that makes another look at the folder necessary.
    private struct Trigger: Equatable {
        let revision: Int
        let isReady: Bool
        let rules: [Rule]
    }

    let model: MainModel
    let folder: WatchedFolder
    let tidy: Tidy

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var previewed: URL?

    var body: some View {
        let groups = tidy.groups
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                CleanUpHeader(model: model, folder: folder, tidy: tidy, groups: groups)
                notices
                if !groups.isEmpty {
                    TidyCard {
                        ForEach(Array(groups.enumerated()), id: \.element.id) { index, group in
                            if index > 0 { Divider() }
                            TidyGroupRow(model: model, tidy: tidy, group: group) { previewed = $0 }
                        }
                    }
                }
                if let item = tidy.question {
                    QuestionCard(model: model, tidy: tidy, item: item) { previewed = $0 }
                }
                if !tidy.unplaced.isEmpty { UnplacedCard(model: model, tidy: tidy) }
                if groups.isEmpty, tidy.question == nil, tidy.unplaced.isEmpty, !tidy.isChecking, folder.access == .ready {
                    ContentUnavailableView("All tidy", systemImage: "checkmark.circle",
                                           description: Text("New files will show up here."))
                        .padding(.vertical, Spacing.l)
                }
                DoneList(model: model, tidy: tidy)
                CleanUpFooter(model: model, folder: folder, tidy: tidy)
            }
            .frame(maxWidth: 720, alignment: .leading)
            .padding(Spacing.l)
            .frame(maxWidth: .infinity)
        }
        .disabled(tidy.isWorking)
        .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: groups.map(\.id))
        .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: tidy.done.map(\.id))
        .quickLookPreview($previewed)
        .task(id: Trigger(revision: model.activity.revision, isReady: folder.access == .ready, rules: folder.rules)) {
            await tidy.refresh(from: model)
        }
    }

    @ViewBuilder
    private var notices: some View {
        if folder.access != .ready {
            FolderProblem(model: model, folder: folder)
        } else if let blocked = tidy.blockedFolder {
            AccessNotice(model: model, destination: blocked)
        } else if model.places.isEmpty, !(model.preferences.dismissedSuggestions[folder.id] ?? []).contains(MainModel.placesKey) {
            SuggestionBanner(message: "Show Lamlem where your things live, and it can find a place for more of these files.",
                             action: "Choose folders…") {
                model.isChoosingPlaces = true
            } dismiss: {
                model.preferences.dismissedSuggestions[folder.id, default: []].append(MainModel.placesKey)
            }
        }
    }
}

struct TidyCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .background(Palette.cardFill, in: RoundedRectangle(cornerRadius: Radius.large))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.large).strokeBorder(Palette.separator)
            }
    }
}
