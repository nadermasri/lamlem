import Foundation

/// The website that most files were downloaded from.
enum Websites {
    /// Search, mail and chat services carry files of every sort.
    private static let ignored = [
        "google.com", "googleusercontent.com", "bing.com", "duckduckgo.com", "live.com", "office.com", "office365.com",
        "yahoo.com", "icloud.com", "whatsapp.com", "wetransfer.com", "dropbox.com", "localhost"
    ]

    static func common(in files: [FileInfo], atLeast minimum: Int) -> (host: String, files: [FileInfo])? {
        let groups = Dictionary(grouping: files, by: host(of:))
        let best = groups.compactMap { host, files in host.map { (host: $0, files: files) } }
            .max { ($0.files.count, $1.host) < ($1.files.count, $0.host) }
        guard let best, best.files.count >= minimum else { return nil }
        return best
    }

    /// macOS lists the file's own address first and the page it was on last. The page is the one people know.
    private static func host(of file: FileInfo) -> String? {
        for address in file.sourceURLs.reversed() {
            guard let url = URL(string: address), ["http", "https"].contains(url.scheme?.lowercased()),
                  var host = url.host()?.lowercased()
            else { continue }
            if host.hasPrefix("www.") { host.removeFirst(4) }
            let isName = host.contains(".") && host.contains(where: \.isLetter) && !host.contains(":")
            guard isName, !ignored.contains(where: { host == $0 || host.hasSuffix("." + $0) }) else { return nil }
            return host
        }
        return nil
    }
}
