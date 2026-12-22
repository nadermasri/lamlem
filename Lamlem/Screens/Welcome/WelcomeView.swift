import SwiftUI

struct WelcomeView: View {
    private enum Page: Int, CaseIterable {
        case intro, folders, access, packs
    }

    let model: MainModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = Page.intro

    var body: some View {
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(page)
                .transition(.opacity)
            Divider()
            footer
        }
        .frame(width: 780, height: 560)
        .interactiveDismissDisabled()
        .onDisappear { model.finishWelcome() }
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case .intro: WelcomeIntro()
        case .folders: WelcomeFolders(model: model)
        case .access: WelcomeAccess()
        case .packs: WelcomePacks(model: model)
        }
    }

    private var footer: some View {
        HStack {
            if page == .intro {
                Button("Skip") { dismiss() }
            } else {
                Button("Back") { go(by: -1) }
            }
            Spacer()
            if page == .packs {
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Continue") { go(by: 1) }
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.watchedFolders.isEmpty)
            }
        }
        .overlay {
            Text("\(page.rawValue + 1) of \(Page.allCases.count)")
                .font(TypeStyle.caption)
                .foregroundStyle(.secondary)
        }
        .padding(Spacing.m)
    }

    private func go(by step: Int) {
        guard let next = Page(rawValue: page.rawValue + step) else { return }
        withAnimation(Motion.animation(Motion.standard, reduceMotion: reduceMotion)) { page = next }
    }
}
