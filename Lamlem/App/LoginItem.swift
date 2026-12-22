import Observation
import ServiceManagement

/// Opens the app when the user logs in. Off until they turn it on.
@MainActor
@Observable
final class LoginItem {
    enum State {
        case off, on
        /// The user has to agree in System Settings.
        case needsApproval
        case failed
    }

    private(set) var state = State.off

    init() { refresh() }

    func refresh() {
        state = switch SMAppService.mainApp.status {
        case .enabled: .on
        case .requiresApproval: .needsApproval
        default: .off
        }
    }

    func set(_ isOn: Bool) {
        do {
            if isOn { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            refresh()
        } catch {
            refresh()
            if isOn, state == .off { state = .failed }
        }
    }

    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
