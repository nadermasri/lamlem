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
        for name in ["Lecture 4", "Lecture 5"] {
            try FileManager.default.copyItem(at: downloads.appending(path: name + ".pdf"), to: downloads.appending(path: name + " (1).pdf"))
        }
        try pdf("scan0012.pdf", "Assignment 2\nMATH 218 Linear Algebra\nDue Friday", in: downloads)
        try pdf("cs201 midterm 2024.pdf", "CS 201 Data Structures\nMidterm Exam\nAnswer all questions.", in: downloads)
        try pdf("CS 201 stuff.pdf", "CS 201 Data Structures\nPlease keep this.", in: downloads)
        try picture("Screenshot 3.png", in: downloads)
        try picture("Screenshot 4.png", ["Hash tables", "Collisions: chaining, open addressing", "Slide 12"], in: downloads)
        try pdf("download (3).pdf", "Chocolate cake\n200 g flour, 3 eggs, 100 g cocoa\nBake for 35 minutes.", in: downloads)
        try pdf("(1).pdf", "Hotel booking confirmation\nParis, 3 nights, breakfast included\nCheck in 4 July", in: downloads)
        try pdf("cafe.pdf", "RECEIPT\nCorner Cafe\nDate: 2026-12-17\nTotal paid: 14.50\nThank you", in: downloads)
        for name in ["Viewer-3.0.dmg", "report.txt", "project.zip", "birthday.mov"] { try text(name, in: downloads) }
        try text("meeting notes.txt", in: workspace.folder("Desktop"))
        for (name, folder) in [("Screenshot 1.png", "Screenshots"), ("Screenshot 2.png", "Desktop")] {
            try markAsScreenshot(text(name, in: workspace.folder(folder)))
        }
    }

    /// Folders like the ones a student keeps, for trying out My folders.
    static func addSchool(to workspace: Workspace) throws {
        for path in ["Spring 2026/CS 101/Lectures", "Fall 2026/CS 201 Data Structures/Lectures",
                     "Fall 2026/CS 201 Data Structures/Sample exams", "Fall 2026/CS 201 Data Structures/Assignments",
                     "Fall 2026/MATH 218 Linear Algebra/Lectures", "Fall 2026/MATH 218 Linear Algebra/Assignments"] {
            try FileManager.default.createDirectory(at: workspace.folder("School/" + path), withIntermediateDirectories: true)
        }
        for path in ["Documents/Travel", "Pictures/Nature", "Pictures/Family"] {
            try FileManager.default.createDirectory(at: workspace.folder(path), withIntermediateDirectories: true)
        }
    }

    /// Colors, or lines of text as in a screenshot of a document.
    private static func picture(_ name: String, _ lines: [String] = [], in folder: URL) throws {
        let image = NSImage(size: NSSize(width: 320, height: 200), flipped: false) { frame in
            guard !lines.isEmpty else {
                NSGradient(starting: .systemTeal, ending: .systemIndigo)?.draw(in: frame, angle: 45)
                return true
            }
            NSColor.white.setFill()
            frame.fill()
            (lines.joined(separator: "\n\n") as NSString).draw(
                in: frame.insetBy(dx: 16, dy: 16), withAttributes: [.font: NSFont.systemFont(ofSize: 16), .foregroundColor: NSColor.black])
            return true
        }
        guard let tiff = image.tiffRepresentation,
              let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:])
        else { throw CocoaError(.fileWriteUnknown) }
        try png.write(to: folder.appending(path: name))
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
