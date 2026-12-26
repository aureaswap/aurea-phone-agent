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

    func testDuplicateExtrasKeepsFirst() {
        let extras = AureaPhoneCleanup.duplicateExtras(
            AureaPhoneCleanup.sampleCandidates)
        XCTAssertEqual(extras.count, 1)
        XCTAssertEqual(extras.first?.id, "sample-dup-2")
    }

    func testLargeAndOld() {
        let samples = AureaPhoneCleanup.sampleCandidates
        XCTAssertEqual(
            AureaPhoneCleanup.largeFiles(samples).count, 2)
        XCTAssertEqual(
            AureaPhoneCleanup.oldDownloads(samples).count, 1)
        XCTAssertEqual(
            AureaPhoneCleanup.oldDownloads(
                samples, days: 365).count, 0)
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
        var items = AureaPhoneCleanup.sampleCandidates
        items[0].selected = true
        items[2].selected = true
        XCTAssertEqual(
            AureaPhoneCleanup.selectedBytes(items),
            4_200_000 + 850_000_000)
    }
}
