import AppKit

enum SampleFiles {
    static func addSorted(to workspace: Workspace) throws {
        for name in ["notes.txt", "todo.txt"] { try text(name, in: workspace.folder("Desktop")) }
        try pdf("invoice-0041.pdf", "INVOICE No. 0041\nNorthwind Traders Ltd\nAmount due: 120.00",
                in: workspace.folder("Downloads"))
        try text("Editor-2.1.dmg", in: workspace.folder("Downloads"))
    }

    static func addWaiting(to workspace: Workspace) throws {
        let downloads = workspace.folder("Downloads")
        try pdf("invoice_march.pdf", "INVOICE No. 0042\nContoso Ltd\nDate: 2026-12-15\nAmount due: 89.00", in: downloads)
        try pdf("scan0007.pdf", """
        INVOICE No. 0043\nNorthwind Traders Ltd\nDate: 2026-12-18\nAmount due: 420.00\nPlease pay within 30 days.
        """, in: downloads)
        for (number, topic) in [(4, "Linked Lists"), (5, "Stacks"), (6, "Queues"), (7, "Binary Search Trees")] {
            try pdf("Lecture \(number).pdf", "CS 201 Data Structures\nLecture \(number): \(topic)", in: downloads)
        }
        try pdf("cafe.pdf", "RECEIPT\nCorner Cafe\nDate: 2026-12-17\nTotal paid: 14.50\nThank you", in: downloads)
        for name in ["Viewer-3.0.dmg", "beach.jpg", "report.txt", "project.zip", "birthday.mov"] { try text(name, in: downloads) }
        try text("meeting notes.txt", in: workspace.folder("Desktop"))
        for (name, folder) in [("Screenshot 1.png", "Screenshots"), ("Screenshot 2.png", "Desktop")] {
            try markAsScreenshot(text(name, in: workspace.folder(folder)))
        }
    }

    @discardableResult
    private static func text(_ name: String, in folder: URL) throws -> URL {
        let url = folder.appending(path: name)
        try Data(name.utf8).write(to: url)
        return url
    }

    private static func pdf(_ name: String, _ text: String, in folder: URL) throws {
        var page = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let context = CGContext(folder.appending(path: name) as CFURL, mediaBox: &page, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        context.beginPDFPage(nil)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 18)])
            .draw(in: page.insetBy(dx: 50, dy: 50))
        NSGraphicsContext.restoreGraphicsState()
        context.endPDFPage()
        context.closePDF()
    }

    private static func markAsScreenshot(_ url: URL) throws {
        let value = try PropertyListSerialization.data(fromPropertyList: true, format: .binary, options: 0)
        _ = value.withUnsafeBytes {
            setxattr(url.path, "com.apple.metadata:kMDItemIsScreenCapture", $0.baseAddress, $0.count, 0, 0)
        }
    }
}
