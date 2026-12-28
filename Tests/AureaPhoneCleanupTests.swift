import XCTest
@testable import AureaPhoneAgent

final class AureaPhoneCleanupTests: XCTestCase {
    func testHonestPreparingState() {
        XCTAssertEqual(AureaPhoneCleanup.title,
                       "容量クリーンアップ")
        XCTAssertEqual(AureaPhoneCleanup.preparing, "準備中")
        XCTAssertTrue(AureaPhoneCleanup.note
            .contains("自動削除はしません"))
        XCTAssertTrue(AureaPhoneCleanup
            .irreversibleWarning.contains("復元できません"))
        XCTAssertTrue(AureaPhoneCleanup.osLimitNote
            .contains("他のアプリのキャッシュ"))
        XCTAssertEqual(AureaPhoneCleanup.labels.count, 16)
        for (_, labels) in AureaPhoneCleanup.labels {
            XCTAssertEqual(labels.count, 8)
        }
    }

    func testFormatAndStorage() {
        XCTAssertEqual(
            AureaPhoneCleanup.formatBytes(512), "512 B")
        XCTAssertEqual(
            AureaPhoneCleanup.formatBytes(1536), "1.5 KB")
        let storage = AureaPhoneCleanup.Storage(
            totalBytes: 100, freeBytes: 25)
        XCTAssertEqual(storage.usedBytes, 75)
        XCTAssertEqual(storage.freePercent, 25)
    }

    private func scannedRows()
        -> [AureaPhoneCleanup.Candidate] {
        let key = AureaPhoneCleanup.duplicateKey(
            bytes: 4_200_000, width: 4032, height: 3024,
            createdSeconds: 1_700_000_000)
        return [
            AureaPhoneCleanup.Candidate(
                id: "asset-1", name: "photo-a.jpg",
                category: .largeFiles, bytes: 4_200_000,
                contentKey: key, locator: "asset-1"),
            AureaPhoneCleanup.Candidate(
                id: "asset-2", name: "photo-a-copy.jpg",
                category: .largeFiles, bytes: 4_200_000,
                contentKey: key, locator: "asset-2"),
            AureaPhoneCleanup.Candidate(
                id: "asset-3", name: "movie.mov",
                category: .largeFiles, bytes: 850_000_000,
                locator: "asset-3"),
            AureaPhoneCleanup.Candidate(
                id: "/docs/old.zip", name: "old.zip",
                category: .oldDownloads, bytes: 120_000_000,
                ageDays: 180, locator: "/docs/old.zip"),
            AureaPhoneCleanup.Candidate(
                id: "asset-5", name: "small.jpg",
                category: .largeFiles, bytes: 500_000,
                locator: "asset-5"),
        ]
    }

    func testDuplicateExtrasKeepsFirst() {
        let extras = AureaPhoneCleanup.duplicateExtras(
            scannedRows())
        XCTAssertEqual(extras.count, 1)
        XCTAssertEqual(extras.first?.id, "asset-2")
        XCTAssertNil(AureaPhoneCleanup.duplicateKey(
            bytes: 100, width: 10, height: 10,
            createdSeconds: 0))
    }

    func testLargeAndOld() {
        let rows = scannedRows()
        XCTAssertEqual(
            AureaPhoneCleanup.largeFiles(rows).count, 2)
        XCTAssertEqual(
            AureaPhoneCleanup.oldDownloads(rows).count, 1)
        XCTAssertEqual(
            AureaPhoneCleanup.oldDownloads(
                rows, days: 365).count, 0)
    }

    func testClassifyScannedDedupesAndCaps() {
        let classified = AureaPhoneCleanup
            .classifyScanned(scannedRows())
        XCTAssertEqual(classified.count, 3)
        XCTAssertEqual(
            classified.first {
                $0.id == "asset-2"
            }?.category, .duplicatePhotos)
        XCTAssertFalse(classified.contains {
            $0.id == "asset-1" || $0.id == "asset-5"
        })
        XCTAssertEqual(classified.first?.id, "asset-3")
        XCTAssertEqual(
            AureaPhoneCleanup.classifyScanned(
                scannedRows(), cap: 2).count, 2)
        XCTAssertTrue(AureaPhoneCleanup
            .scanSummary(classified).contains("候補3件"))
        XCTAssertTrue(AureaPhoneCleanup.permissionLabel
            .contains("許可"))
    }

    func testDeleteGateNeverAutomatic() {
        XCTAssertEqual(AureaPhoneCleanup.deleteGate(
            selectedCount: 3, userConfirmed: true,
            emergencyStopped: true),
            .blockedEmergencyStop)
        XCTAssertEqual(AureaPhoneCleanup.deleteGate(
            selectedCount: 0, userConfirmed: true,
            emergencyStopped: false),
            .blockedNothingSelected)
        XCTAssertEqual(AureaPhoneCleanup.deleteGate(
            selectedCount: 3, userConfirmed: false,
            emergencyStopped: false),
            .blockedNoConfirmation)
        XCTAssertEqual(AureaPhoneCleanup.deleteGate(
            selectedCount: 3, userConfirmed: true,
            emergencyStopped: false), .ready)
    }

    func testSelectedBytes() {
        var items = scannedRows()
        items[0].selected = true
        items[2].selected = true
        XCTAssertEqual(
            AureaPhoneCleanup.selectedBytes(items),
            4_200_000 + 850_000_000)
    }
}
