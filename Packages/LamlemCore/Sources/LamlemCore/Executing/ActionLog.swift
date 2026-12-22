import Foundation

/// An append-only log, one JSON object per line. Earlier lines are never rewritten.
public actor ActionLog {
    private enum Event: Codable {
        case started(ActionRecord)
        case finished(id: UUID, destination: URL?, identity: FileIdentity?)
        case failed(id: UUID, failure: ActionFailure)
        case undoStarted(id: UUID)
        case undoFinished(id: UUID, restoration: ActionRecord.Restoration)
        case undoFailed(id: UUID)
    }

    public private(set) var records: [ActionRecord] = []
    /// Lines that could not be read, for example after a power cut. They stay in the file.
    public private(set) var unreadableLines = 0

    private let handle: FileHandle
    private var positions: [UUID: Int] = [:]

    public init(url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let descriptor = open(url.path, O_RDWR | O_CREAT | O_APPEND | O_CLOEXEC, 0o600)
        guard descriptor >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)

        let data = try handle.readToEnd() ?? Data()
        var loaded: [ActionRecord] = []
        var index: [UUID: Int] = [:]
        for line in data.split(separator: UInt8(ascii: "\n")) {
            if let event = try? JSONDecoder().decode(Event.self, from: line) {
                Self.apply(event, to: &loaded, positions: &index)
            } else {
                unreadableLines += 1
            }
        }
        records = loaded
        positions = index
        // Keeps a half-written last line from swallowing the next one.
        if let last = data.last, last != UInt8(ascii: "\n") {
            try handle.write(contentsOf: Data("\n".utf8))
        }
    }

    func start(_ record: ActionRecord) throws {
        try append(.started(record))
    }

    func finish(_ id: UUID, destination: URL?, identity: FileIdentity?) throws {
        try append(.finished(id: id, destination: destination, identity: identity))
    }

    func fail(_ id: UUID, _ failure: ActionFailure) throws {
        try append(.failed(id: id, failure: failure))
    }

    func startUndo(_ id: UUID) throws {
        try append(.undoStarted(id: id))
    }

    func finishUndo(_ id: UUID, _ restoration: ActionRecord.Restoration) throws {
        try append(.undoFinished(id: id, restoration: restoration))
    }

    func failUndo(_ id: UUID) throws {
        try append(.undoFailed(id: id))
    }

    private func append(_ event: Event) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        try handle.write(contentsOf: encoder.encode(event) + Data("\n".utf8))
        try handle.synchronize()
        Self.apply(event, to: &records, positions: &positions)
    }

    private static func apply(_ event: Event, to records: inout [ActionRecord], positions: inout [UUID: Int]) {
        switch event {
        case .started(let record):
            positions[record.id] = records.count
            records.append(record)
        case .finished(let id, let destination, let identity):
            guard let position = positions[id] else { return }
            records[position].status = .done
            records[position].destination = destination
            records[position].identity = identity
        case .failed(let id, let failure):
            guard let position = positions[id] else { return }
            records[position].status = .failed(failure)
        case .undoStarted(let id):
            guard let position = positions[id] else { return }
            records[position].status = .undoing
        case .undoFinished(let id, let restoration):
            guard let position = positions[id] else { return }
            records[position].status = .undone(restoration)
        case .undoFailed(let id):
            guard let position = positions[id] else { return }
            records[position].status = .done
        }
    }
}
