import UniformTypeIdentifiers

public enum FileKind: String, Codable, Sendable, CaseIterable {
    case pdf, image, video, audio, archive, installer, document, spreadsheet, presentation, other

    public static func of(fileExtension: String) -> FileKind {
        let ext = fileExtension.lowercased()
        if ["dmg", "pkg", "mpkg", "iso", "xip"].contains(ext) { return .installer }
        guard let type = UTType(filenameExtension: ext) else { return .other }
        if type.conforms(to: .pdf) { return .pdf }
        if type.conforms(to: .image) { return .image }
        if type.conforms(to: .movie) { return .video }
        if type.conforms(to: .audio) { return .audio }
        if type.conforms(to: .archive) { return .archive }
        if type.conforms(to: .presentation) { return .presentation }
        if type.conforms(to: .spreadsheet) { return .spreadsheet }
        if type.conforms(to: .text) || type.conforms(to: .compositeContent) { return .document }
        return .other
    }
}
