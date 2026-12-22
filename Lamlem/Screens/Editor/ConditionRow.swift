import LamlemCore
import SwiftUI

struct ConditionRow: View {
    @Binding var condition: Condition
    let remove: () -> Void

    var body: some View {
        HStack {
            field
                .frame(maxWidth: .infinity, alignment: .leading)
            RemoveButton(action: remove)
        }
    }

    @ViewBuilder
    private var field: some View {
        switch condition {
        case .kind(let kind):
            Picker("Kind", selection: value(kind, Condition.kind)) {
                ForEach(FileKind.allCases, id: \.self) { Text(verbatim: $0.label.startingUppercase).tag($0) }
            }
        case .documentType(let type):
            Picker("Document type", selection: value(type, Condition.documentType)) {
                ForEach(DocumentType.allCases, id: \.self) { Text(verbatim: $0.label.startingUppercase).tag($0) }
            }
        case .fileExtension(let list):
            ListField(label: "Extension", prompt: "pdf, docx", list: value(list, Condition.fileExtension))
        case .nameContains(let text): TextField("Name contains", text: value(text, Condition.nameContains))
        case .nameMatches(let text): TextField("Name matches pattern", text: value(text, Condition.nameMatches))
        case .sourceDomain(let text):
            TextField("From website", text: value(text, Condition.sourceDomain), prompt: Text(verbatim: "example.com"))
        case .sourceURLContains(let text):
            TextField("Source link contains", text: value(text, Condition.sourceURLContains))
        case .pdfTextContains(let text): TextField("PDF text contains", text: value(text, Condition.pdfTextContains))
        case .olderThan(let days, let field):
            AgeField(label: "Older than", days: value(days) { .olderThan(days: $0, since: field) },
                     field: value(field) { .olderThan(days: days, since: $0) })
        case .newerThan(let days, let field):
            AgeField(label: "Newer than", days: value(days) { .newerThan(days: $0, since: field) },
                     field: value(field) { .newerThan(days: days, since: $0) })
        case .largerThan(let bytes): SizeField(label: "Larger than", bytes: value(bytes, Condition.largerThan))
        case .smallerThan(let bytes): SizeField(label: "Smaller than", bytes: value(bytes, Condition.smallerThan))
        case .isScreenshot: Text("Is a screenshot")
        }
    }

    private func value<Value>(_ current: Value, _ make: @escaping (Value) -> Condition) -> Binding<Value> {
        Binding(get: { current }, set: { condition = make($0) })
    }
}

private struct AgeField: View {
    let label: LocalizedStringKey
    @Binding var days: Int
    @Binding var field: DateField

    var body: some View {
        HStack {
            TextField(label, value: Binding(get: { days }, set: { days = min(max($0, 0), 36_500) }), format: .number)
            Text("days")
            Picker("Date to use", selection: $field) {
                ForEach([DateField.added, .created, .modified], id: \.self) { Text(verbatim: $0.label).tag($0) }
            }
            .labelsHidden()
            .fixedSize()
        }
    }
}

private struct SizeField: View {
    let label: LocalizedStringKey
    @Binding var bytes: Int64

    var body: some View {
        HStack {
            TextField(label, value: megabytes, format: .number)
            Text("MB")
        }
    }

    private var megabytes: Binding<Double> {
        Binding(get: { Double(bytes) / 1_000_000 },
                set: { bytes = Int64(min(max($0, 0), 1_000_000_000) * 1_000_000) })
    }
}
