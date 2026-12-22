import Sparkle
import SwiftUI

/// Checks for signed updates. Sparkle asks before it ever checks by itself.
@MainActor
@Observable
final class Updater {
    private(set) var canCheck = false
    var checksAutomatically = false {
        didSet {
            guard let updater = controller?.updater, updater.automaticallyChecksForUpdates != checksAutomatically
            else { return }
            updater.automaticallyChecksForUpdates = checksAutomatically
        }
    }

    private let controller: SPUStandardUpdaterController?
    private var observations: [NSKeyValueObservation] = []

    /// Builds without a public key cannot verify updates, so they have no updater at all.
    init() {
        let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String ?? ""
        controller = key.isEmpty
            ? nil
            : SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        guard let updater = controller?.updater else { return }
        observations = [
            updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { [weak self] _, change in
                let value = change.newValue ?? false
                Task { @MainActor in self?.canCheck = value }
            },
            updater.observe(\.automaticallyChecksForUpdates, options: [.initial, .new]) { [weak self] _, change in
                let value = change.newValue ?? false
                Task { @MainActor in self?.checksAutomatically = value }
            }
        ]
    }

    var isAvailable: Bool { controller != nil }

    func check() {
        controller?.checkForUpdates(nil)
    }
}

struct UpdateCommands: Commands {
    @Bindable var updater: Updater

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            if updater.isAvailable {
                Button("Check for Updates…") { updater.check() }
                    .disabled(!updater.canCheck)
                Toggle("Check for updates automatically", isOn: $updater.checksAutomatically)
            }
        }
    }
}
