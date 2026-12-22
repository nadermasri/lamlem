import FoundationModels
import LamlemCore

/// Apple's on-device model. Nothing leaves the Mac.
public enum Intelligence {
    public enum Status: Sendable, Equatable {
        case available
        case needsNewerMacOS
        case deviceNotEligible
        case turnedOff
        case modelNotReady
        case unavailable
    }

    public static var status: Status {
        guard #available(macOS 26.0, *) else { return .needsNewerMacOS }
        switch SystemLanguageModel.default.availability {
        case .available: return .available
        case .unavailable(.deviceNotEligible): return .deviceNotEligible
        case .unavailable(.appleIntelligenceNotEnabled): return .turnedOff
        case .unavailable(.modelNotReady): return .modelNotReady
        case .unavailable: return .unavailable
        }
    }

    public static func makeClassifier() -> (any DocumentClassifying)? {
        guard #available(macOS 26.0, *), status == .available else { return nil }
        return OnDeviceClassifier()
    }
}
