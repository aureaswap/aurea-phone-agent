// Connectivity detection + on-device model package
// store for Dive offline mode (2026-12-27, preparing).
// NWPathMonitor is the real signal (the old build
// inferred "offline" from any server failure). The
// model store only accepts a package after manifest
// validation and a SHA-256 check; no package ships
// with the app, so the honest state is 未導入 until
// the user approves a download while online. The
// inference runtime is not integrated yet, so
// modelReady stays false even with a package present
// -- preparing is never faked.
#if !LAB_PAD
import Foundation
import Network
import CryptoKit

@MainActor
final class AureaConnectivity: ObservableObject {
    @Published private(set) var state:
        AureaOfflineMode.Connectivity = .unknown
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(
        label: "aurea.connectivity")

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let next: AureaOfflineMode.Connectivity =
                path.status == .satisfied
                ? .online : .offline
            Task { @MainActor in
                self?.state = next
            }
        }
        monitor.start(queue: queue)
    }

    deinit { monitor.cancel() }
}

/// Verified-package store under Application Support.
/// Layout: AureaOfflineModel/manifest.json +
/// AureaOfflineModel/<fileName>. Install is a
/// two-step gate (validate -> approve -> verify hash
/// -> move into place); a partial or mismatched file
/// is never treated as installed.
enum AureaOfflineModelStore {
    static let folderName = "AureaOfflineModel"
    static let manifestName = "manifest.json"

    static func folder() -> URL? {
        FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask).first?
            .appendingPathComponent(folderName)
    }

    static func deviceRamBytes() -> Int64 {
        Int64(ProcessInfo.processInfo.physicalMemory)
    }

    static func freeStorageBytes() -> Int64 {
        guard let folder = folder(),
              let values = try? folder.resourceValues(
                forKeys: [
                    .volumeAvailableCapacityForImportantUsageKey
                ]),
              let free = values
                .volumeAvailableCapacityForImportantUsage
        else { return 0 }
        return Int64(free)
    }

    static func loadManifest() -> AureaOfflineMode
        .ModelManifest? {
        guard let url = folder()?
            .appendingPathComponent(manifestName),
              let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization
                .jsonObject(with: data)
                as? [String: Any],
              let packageId = obj["packageId"] as? String,
              let version = obj["version"] as? String,
              let fileName = obj["fileName"] as? String,
              let format = obj["format"] as? String,
              let size = (obj["sizeBytes"] as? NSNumber)?
                .int64Value,
              let minRam = (obj["minRamBytes"] as? NSNumber)?
                .int64Value,
              let sha = obj["sha256"] as? String,
              let source = obj["sourceURL"] as? String
        else { return nil }
        return AureaOfflineMode.ModelManifest(
            packageId: packageId, version: version,
            fileName: fileName, format: format,
            sizeBytes: size, minRamBytes: minRam,
            sha256: sha, sourceURL: source,
            telemetryVerified: obj["telemetryVerified"]
                as? Bool ?? false,
            remoteCode: obj["remoteCode"] as? Bool
                ?? false)
    }

    /// True only when a manifest validates against
    /// this device and the package file is present
    /// with the declared size. Full hash verification
    /// happens at install time (hashVerified below).
    static func packageInstalled() -> Bool {
        guard let m = loadManifest(),
              let folder = folder() else { return false }
        let verdict = AureaOfflineMode.validatePackage(
            m, actualSha256: nil,
            deviceRamBytes: deviceRamBytes(),
            freeStorageBytes: freeStorageBytes(),
            forConfidentialUse: true)
        guard verdict == .accepted else { return false }
        let file = folder.appendingPathComponent(
            m.fileName)
        let size = (try? FileManager.default
            .attributesOfItem(atPath: file.path))?[
                .size] as? NSNumber
        return size?.int64Value == m.sizeBytes
    }

    static func sha256Hex(of file: URL) -> String? {
        guard let handle = try? FileHandle(
            forReadingFrom: file) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let chunk = handle.readData(
                ofLength: 1 << 20)
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize()
            .map { String(format: "%02x", $0) }
            .joined()
    }

    /// Install gate: approval + hash + verdict must
    /// all pass before anything is moved into place.
    /// Returns a short internal reason on refusal.
    static func install(
        manifest: AureaOfflineMode.ModelManifest,
        downloadedFile: URL,
        approved: Bool,
        emergencyStopped: Bool
    ) -> String? {
        let actual = sha256Hex(of: downloadedFile)
        let verdict = AureaOfflineMode.validatePackage(
            manifest, actualSha256: actual,
            deviceRamBytes: deviceRamBytes(),
            freeStorageBytes: freeStorageBytes(),
            forConfidentialUse: true)
        guard AureaOfflineMode.mayInstall(
            verdict: verdict, approved: approved,
            hashVerified: actual != nil
                && actual?.lowercased()
                    == manifest.sha256.lowercased(),
            emergencyStopped: emergencyStopped)
        else {
            if case .rejected(let reason) = verdict {
                return reason
            }
            return "not_approved"
        }
        guard let folder = folder() else {
            return "storage_unavailable"
        }
        do {
            try FileManager.default.createDirectory(
                at: folder,
                withIntermediateDirectories: true)
            let dest = folder.appendingPathComponent(
                manifest.fileName)
            if FileManager.default
                .fileExists(atPath: dest.path) {
                try FileManager.default
                    .removeItem(at: dest)
            }
            try FileManager.default.moveItem(
                at: downloadedFile, to: dest)
            let manifestData = try JSONSerialization
                .data(withJSONObject: [
                    "packageId": manifest.packageId,
                    "version": manifest.version,
                    "fileName": manifest.fileName,
                    "format": manifest.format,
                    "sizeBytes": manifest.sizeBytes,
                    "minRamBytes": manifest.minRamBytes,
                    "sha256": manifest.sha256,
                    "sourceURL": manifest.sourceURL,
                    "telemetryVerified":
                        manifest.telemetryVerified,
                    "remoteCode": manifest.remoteCode,
                ])
            try manifestData.write(
                to: folder.appendingPathComponent(
                    manifestName),
                options: .atomic)
            return nil
        } catch {
            return "install_failed"
        }
    }

    /// The on-device inference runtime is not
    /// integrated yet (準備中): a verified package
    /// alone never claims answers.
    static var runtimeReady: Bool { false }

    static var modelReady: Bool {
        packageInstalled() && runtimeReady
    }
}
#endif
