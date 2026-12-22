@MainActor
enum SampleData {
    static let folders: [SampleFolder] = [downloads, desktop, screenshots]

    static let downloads = SampleFolder(
        id: "downloads",
        name: "Downloads",
        symbol: "arrow.down.circle",
        filesToday: 7,
        rules: [invoices, installers, photos],
        suggestion: "You often download slides named “Lecture”. Keep them together?"
    )

    static let desktop = SampleFolder(
        id: "desktop",
        name: "Desktop",
        symbol: "menubar.dock.rectangle",
        filesToday: 2,
        rules: [oldFiles]
    )

    static let screenshots = SampleFolder(
        id: "screenshots",
        name: "Screenshots",
        symbol: "camera.viewfinder",
        filesToday: 0,
        rules: []
    )

    static let invoices = SampleRule(
        id: "invoices",
        name: "Invoices",
        summary: "Moves PDFs with “invoice” in the name to Invoices",
        symbol: "doc.text",
        filesThisWeek: 4,
        isOn: true,
        conditions: [
            SampleStep(symbol: "doc", text: "Kind is PDF"),
            SampleStep(symbol: "textformat", text: "Name contains “invoice”")
        ],
        actions: [
            SampleStep(symbol: "pencil", text: "Rename to {date} {vendor}"),
            SampleStep(symbol: "folder", text: "Move to Invoices")
        ],
        matches: [
            SampleMatch(fileName: "invoice-0042.pdf", result: "2026-12-18 Northwind.pdf"),
            SampleMatch(fileName: "invoice_march.pdf", result: "2026-12-15 Contoso.pdf")
        ]
    )

    static let installers = SampleRule(
        id: "installers",
        name: "Old installers",
        summary: "Moves disk images older than 14 days to the Trash",
        symbol: "shippingbox",
        filesThisWeek: 2,
        isOn: true,
        conditions: [
            SampleStep(symbol: "doc", text: "Extension is dmg or pkg"),
            SampleStep(symbol: "calendar", text: "Older than 14 days")
        ],
        actions: [SampleStep(symbol: "trash", text: "Move to Trash")],
        matches: [SampleMatch(fileName: "Editor-2.1.dmg", result: "Trash")]
    )

    static let photos = SampleRule(
        id: "photos",
        name: "Photos",
        summary: "Moves images to Pictures",
        symbol: "photo",
        filesThisWeek: 0,
        isOn: false,
        conditions: [SampleStep(symbol: "photo", text: "Kind is image")],
        actions: [SampleStep(symbol: "folder", text: "Move to Pictures")],
        matches: []
    )

    static let oldFiles = SampleRule(
        id: "old-files",
        name: "Tidy old files",
        summary: "Moves files older than 30 days to Archive",
        symbol: "archivebox",
        filesThisWeek: 9,
        isOn: true,
        conditions: [SampleStep(symbol: "calendar", text: "Older than 30 days")],
        actions: [SampleStep(symbol: "folder", text: "Move to Archive")],
        matches: [SampleMatch(fileName: "notes.txt", result: "Archive/notes.txt")]
    )
}
