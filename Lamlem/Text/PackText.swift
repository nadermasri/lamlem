import LamlemCore
import SwiftUI

extension StarterPack {
    var title: LocalizedStringKey {
        switch self {
        case .invoices: "Invoices and receipts"
        case .screenshots: "Screenshots"
        case .installers: "Installers and archives"
        case .student: "Student"
        case .media: "Photos and videos"
        }
    }

    var summary: LocalizedStringKey {
        switch self {
        case .invoices: "Files bills and receipts by date."
        case .screenshots: "Gathers screenshots in one place."
        case .installers: "Clears out old installers and files away archives."
        case .student: "Sorts lecture slides, assignments and papers."
        case .media: "Moves photos and videos out of the way."
        }
    }

    var symbol: String {
        switch self {
        case .invoices: "doc.text"
        case .screenshots: "camera.viewfinder"
        case .installers: "shippingbox"
        case .student: "graduationcap"
        case .media: "photo.on.rectangle"
        }
    }

    /// Where macOS usually puts these files.
    var usualFolderID: String { self == .screenshots ? "desktop" : "downloads" }
}

extension StarterPack.RuleName {
    var label: String {
        switch self {
        case .invoices: String(localized: "Invoices")
        case .receipts: String(localized: "Receipts")
        case .screenshots: String(localized: "Screenshots")
        case .oldInstallers: String(localized: "Old installers")
        case .archives: String(localized: "Archives")
        case .lectures: String(localized: "Lectures")
        case .assignments: String(localized: "Assignments")
        case .papers: String(localized: "Research papers")
        case .photos: String(localized: "Photos")
        case .videos: String(localized: "Videos")
        }
    }
}
