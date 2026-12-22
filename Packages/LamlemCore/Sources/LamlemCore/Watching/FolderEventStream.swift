import CoreServices
import Foundation

/// Calls back when anything under a folder changes. Changes close together arrive as one call.
final class FolderEventStream {
    private final class Handler {
        let onChange: @Sendable () -> Void
        init(_ onChange: @escaping @Sendable () -> Void) { self.onChange = onChange }
    }

    enum Failure: Error {
        case couldNotStart
    }

    private let stream: FSEventStreamRef

    init(folder: URL, latency: TimeInterval, onChange: @escaping @Sendable () -> Void) throws {
        let handler = Unmanaged.passRetained(Handler(onChange))
        defer { handler.release() }
        var context = FSEventStreamContext(
            version: 0,
            info: handler.toOpaque(),
            retain: { info in
                guard let info else { return nil }
                _ = Unmanaged<AnyObject>.fromOpaque(info).retain()
                return info
            },
            release: { info in
                guard let info else { return }
                Unmanaged<AnyObject>.fromOpaque(info).release()
            },
            copyDescription: nil
        )
        let callback: FSEventStreamCallback = { _, info, _, _, _, _ in
            guard let info else { return }
            Unmanaged<Handler>.fromOpaque(info).takeUnretainedValue().onChange()
        }
        let flags = kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagWatchRoot
        guard let stream = FSEventStreamCreate(
            nil, callback, &context, [folder.path] as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow), latency,
            FSEventStreamCreateFlags(flags)
        ) else { throw Failure.couldNotStart }

        FSEventStreamSetDispatchQueue(stream, DispatchQueue(label: "lamlem.folder-events", qos: .utility))
        guard FSEventStreamStart(stream) else {
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
            throw Failure.couldNotStart
        }
        self.stream = stream
    }

    deinit {
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }
}
