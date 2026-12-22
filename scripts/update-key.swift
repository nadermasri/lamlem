// Makes the key pair that signs updates.
//   swift scripts/update-key.swift create   Makes a key once and puts its public half in Config/App.xcconfig
//   swift scripts/update-key.swift public   Prints the public half of the existing key
// The private half stays outside the project. SPARKLE_KEY changes where.
import CryptoKit
import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let environment = ProcessInfo.processInfo.environment
let keyURL = environment["SPARKLE_KEY"].map { URL(fileURLWithPath: $0) }
    ?? FileManager.default.homeDirectoryForCurrentUser.appending(path: ".lamlem/sparkle_private_key")

func publicKey(of seed: Data) throws -> String {
    try Curve25519.Signing.PrivateKey(rawRepresentation: seed).publicKey.rawRepresentation.base64EncodedString()
}

switch CommandLine.arguments.dropFirst().first {
case "public":
    guard let text = try? String(contentsOf: keyURL, encoding: .utf8),
          let seed = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines))
    else { fail("No readable update key at \(keyURL.path)") }
    print(try publicKey(of: seed))

case "create":
    let config = URL(fileURLWithPath: "Config/App.xcconfig")
    guard var lines = try? String(contentsOf: config, encoding: .utf8).components(separatedBy: "\n"),
          let line = lines.firstIndex(where: { $0.hasPrefix("UPDATE_PUBLIC_KEY =") })
    else { fail("Run this from the project folder.") }
    try FileManager.default.createDirectory(
        at: keyURL.deletingLastPathComponent(), withIntermediateDirectories: true,
        attributes: [.posixPermissions: 0o700])
    let seed = Curve25519.Signing.PrivateKey().rawRepresentation
    // O_EXCL: an existing key is never replaced, since installed copies trust only that one.
    let file = open(keyURL.path, O_WRONLY | O_CREAT | O_EXCL, 0o600)
    guard file >= 0 else { fail("Could not create \(keyURL.path). If a key is already there, it was left alone.") }
    try FileHandle(fileDescriptor: file, closeOnDealloc: true).write(contentsOf: Data(seed.base64EncodedString().utf8))
    lines[line] = "UPDATE_PUBLIC_KEY = \(try publicKey(of: seed))"
    try lines.joined(separator: "\n").write(to: config, atomically: true, encoding: .utf8)
    print("Private key saved to \(keyURL.path). Back it up somewhere safe: without it, installed copies cannot be updated.")

default:
    fail("Usage: swift scripts/update-key.swift create|public")
}
