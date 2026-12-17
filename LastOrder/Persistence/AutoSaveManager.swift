import Foundation
import CryptoKit

enum AutoSaveLoadSource: String, Sendable {
    case primary
    case backup
}

struct AutoSaveLoadResult: Sendable {
    let snapshot: AutoSaveSnapshot
    let source: AutoSaveLoadSource
}

enum AutoSaveError: Error, LocalizedError {
    case encodingFailed
    case checksumMismatch
    case noValidSaveFound
    case verificationFailed

    var errorDescription: String? {
        switch self {
        case .encodingFailed: return "Gagal mengenkode snapshot auto-save ke JSON."
        case .checksumMismatch: return "Checksum SHA-256 tidak cocok dengan isi snapshot."
        case .noValidSaveFound: return "Tidak ditemukan autosave.json maupun autosave.bak yang valid."
        case .verificationFailed: return "Verifikasi integritas berkas autosave.tmp gagal."
        }
    }
}

/// Pengelola persistensi atomik dua berkas: autosave.tmp -> autosave.bak -> autosave.json.
/// Checksum SHA-256 dihitung atas JSON dengan field `checksum = ""` dan `.sortedKeys`.
final class AutoSaveManager: Sendable {
    let directoryURL: URL

    var primaryURL: URL { directoryURL.appendingPathComponent("autosave.json") }
    var backupURL: URL { directoryURL.appendingPathComponent("autosave.bak") }
    var tempURL: URL { directoryURL.appendingPathComponent("autosave.tmp") }

    init(directoryURL: URL? = nil) {
        if let directoryURL {
            self.directoryURL = directoryURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            self.directoryURL = appSupport.appendingPathComponent("LastOrder", isDirectory: true)
        }
    }

    /// Menghitung SHA-256 kanonis dari snapshot dengan `checksum` dikosongkan (`""`) dan `sortedKeys`.
    func computeChecksum(for snapshot: AutoSaveSnapshot) throws -> String {
        var copy = snapshot
        copy.checksum = ""
        let encoder = Self.makeEncoder()
        let data = try encoder.encode(copy)
        let digest = SHA256.hash(data: data)
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return "sha256:\(hex)"
    }

    /// Memverifikasi bahwa field `checksum` pada snapshot sesuai dengan isi JSON kanonis.
    func verifyChecksum(for snapshot: AutoSaveSnapshot) throws -> Bool {
        let expected = try computeChecksum(for: snapshot)
        return snapshot.checksum == expected
    }

    /// Menyimpan snapshot secara atomik dengan alur:
    /// 1. Tulis ke autosave.tmp + flush disk
    /// 2. Verifikasi SHA-256 dari berkas temp
    /// 3. Salin autosave.json sebelumnya yang valid ke autosave.bak
    /// 4. Rename atomik autosave.tmp -> autosave.json
    @discardableResult
    func saveSnapshot(_ input: AutoSaveSnapshot) throws -> AutoSaveSnapshot {
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        var snapshot = input
        snapshot.schemaVersion = GameConstants.schemaVersion
        snapshot.savedAt = Self.isoFormatter.string(from: Date())
        snapshot.checksum = try computeChecksum(for: snapshot)

        let encoder = Self.makeEncoder()
        let data = try encoder.encode(snapshot)

        // 1. Tulis ke autosave.tmp dan flush buffer ke disk
        let fm = FileManager.default
        if fm.fileExists(atPath: tempURL.path) {
            try fm.removeItem(at: tempURL)
        }
        guard fm.createFile(atPath: tempURL.path, contents: nil) else {
            throw AutoSaveError.encodingFailed
        }
        let handle = try FileHandle(forWritingTo: tempURL)
        do {
            try handle.write(contentsOf: data)
            try handle.synchronize()
            try handle.close()
        } catch {
            try? handle.close()
            throw error
        }

        // 2. Baca balik & verifikasi SHA-256 pada autosave.tmp
        let tempData = try Data(contentsOf: tempURL)
        let verifiedTemp = try Self.makeDecoder().decode(AutoSaveSnapshot.self, from: tempData)
        guard try verifyChecksum(for: verifiedTemp) else {
            try? fm.removeItem(at: tempURL)
            throw AutoSaveError.verificationFailed
        }

        // 3. Jika autosave.json lama ada dan valid, cadangkan ke autosave.bak
        if fm.fileExists(atPath: primaryURL.path) {
            if let existing = try? readAndVerify(url: primaryURL) {
                _ = existing
                if fm.fileExists(atPath: backupURL.path) {
                    try fm.removeItem(at: backupURL)
                }
                try fm.copyItem(at: primaryURL, to: backupURL)
            }
        }

        // 4. Rename atomik autosave.tmp -> autosave.json
        if fm.fileExists(atPath: primaryURL.path) {
            _ = try fm.replaceItemAt(primaryURL, withItemAt: tempURL, backupItemName: nil, options: [])
        } else {
            try fm.moveItem(at: tempURL, to: primaryURL)
        }

        return snapshot
    }

    /// Mengunci undoBuffer dan menyimpan snapshot seketika (menjaga integritas kematian permanen).
    @discardableResult
    func commitActionSnapshot(_ snapshot: inout AutoSaveSnapshot) throws -> AutoSaveSnapshot {
        snapshot.undoBuffer = .empty
        snapshot.undoBuffer.actionCommitted = true
        snapshot.commitSequence += 1
        let saved = try saveSnapshot(snapshot)
        snapshot = saved
        return saved
    }

    /// Memuat snapshot dari autosave.json; bila rusak atau checksum tidak cocok, beralih ke autosave.bak.
    /// Selalu mengosongkan `pendingPreviewTarget` demi keamanan resume sentuhan.
    func loadSnapshot() throws -> AutoSaveLoadResult {
        if let primary = try? readAndVerify(url: primaryURL) {
            var sanitized = primary
            sanitized.activeBattle?.pendingPreviewTarget = nil
            return AutoSaveLoadResult(snapshot: sanitized, source: .primary)
        }

        if let backup = try? readAndVerify(url: backupURL) {
            var sanitized = backup
            sanitized.activeBattle?.pendingPreviewTarget = nil
            return AutoSaveLoadResult(snapshot: sanitized, source: .backup)
        }

        throw AutoSaveError.noValidSaveFound
    }

    private func readAndVerify(url: URL) throws -> AutoSaveSnapshot {
        let data = try Data(contentsOf: url)
        let decoded = try Self.makeDecoder().decode(AutoSaveSnapshot.self, from: data)
        guard try verifyChecksum(for: decoded) else {
            throw AutoSaveError.checksumMismatch
        }
        return decoded
    }

    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private static func makeDecoder() -> JSONDecoder {
        JSONDecoder()
    }

    private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
}
