import XCTest
@testable import AureaPhoneAgent

final class AureaBulkAccountWizardTests: XCTestCase {
    private let okProfile = AureaBulkAccountWizard.Profile(
        displayName: "テスト", desiredId: "@Test_User1",
        email: "user@example.com")

    func testHonestPreparingState() {
        XCTAssertEqual(AureaBulkAccountWizard.title,
                       "アカウント一括作成")
        XCTAssertEqual(AureaBulkAccountWizard.preparing, "準備中")
        XCTAssertTrue(AureaBulkAccountWizard.note
            .contains("使い回しません"))
        XCTAssertTrue(AureaBulkAccountWizard.note
            .contains("本人確認"))
        XCTAssertTrue(AureaBulkAccountWizard.noReuseNote
            .contains("暗号文"))
        XCTAssertEqual(AureaBulkAccountWizard.labels.count, 16)
        for (_, labels) in AureaBulkAccountWizard.labels {
            XCTAssertEqual(labels.count, 8)
        }
        // No cap wording anywhere (2026-12-26).
        XCTAssertTrue(AureaBulkAccountWizard.selectNote
            .contains("何件でも選べます"))
        XCTAssertTrue(AureaBulkAccountWizard.selectNote
            .contains("キュー"))
        XCTAssertFalse(AureaBulkAccountWizard.selectNote
            .contains("20件"))
        XCTAssertEqual(
            AureaBulkAccountWizard.labels["ja"]?.last,
            "何件でも選べます")
        XCTAssertEqual(
            AureaBulkAccountWizard.labels["en"]?.last,
            "Choose any number of sites")
    }

    func testProfileValidation() {
        XCTAssertEqual(
            AureaBulkAccountWizard.validateProfile(okProfile),
            .ok)
        XCTAssertEqual(
            AureaBulkAccountWizard.normalizeId("@Test_User1"),
            "test_user1")
        for bad in [
            AureaBulkAccountWizard.Profile(
                displayName: " ", desiredId: "test_user1",
                email: "user@example.com"),
            AureaBulkAccountWizard.Profile(
                displayName: "テスト", desiredId: "ab",
                email: "user@example.com"),
            AureaBulkAccountWizard.Profile(
                displayName: "テスト", desiredId: "bad-id!",
                email: "user@example.com"),
            AureaBulkAccountWizard.Profile(
                displayName: "テスト", desiredId: "test_user1",
                email: "not-an-email"),
        ] {
            if case .ok = AureaBulkAccountWizard
                .validateProfile(bad) {
                XCTFail("should be ng: \(bad)")
            }
        }
    }

    func testPasswordsAreStrongAndUniquePerSite() {
        let passwords = (1...50).map { _ in
            AureaBulkAccountWizard.generatePassword()
        }
        for pw in passwords {
            XCTAssertEqual(
                pw.count,
                AureaBulkAccountWizard.passwordLength)
            XCTAssertTrue(pw.contains { $0.isLowercase })
            XCTAssertTrue(pw.contains { $0.isUppercase })
            XCTAssertTrue(pw.contains { $0.isNumber })
            XCTAssertTrue(pw.contains {
                !$0.isLetter && !$0.isNumber
            })
        }
        XCTAssertTrue(
            AureaBulkAccountWizard.allUnique(passwords))
        XCTAssertFalse(AureaBulkAccountWizard.allUnique(
            ["same-password", "same-password"]))
    }

    func testGateBlocksEmergencyStopAndMissingConsent() {
        XCTAssertEqual(
            AureaBulkAccountWizard.gate(
                profile: okProfile, selectedCount: 3,
                consent: true, emergencyStopped: true),
            .blockedEmergencyStop)
        XCTAssertEqual(
            AureaBulkAccountWizard.gate(
                profile: okProfile, selectedCount: 3,
                consent: false, emergencyStopped: false),
            .blockedNoConsent)
        XCTAssertEqual(
            AureaBulkAccountWizard.gate(
                profile: okProfile, selectedCount: 0,
                consent: true, emergencyStopped: false),
            .blockedNoSelection)
        XCTAssertEqual(
            AureaBulkAccountWizard.gate(
                profile: okProfile, selectedCount: 3,
                consent: true, emergencyStopped: false),
            .readyPreparing)
    }

    func testNoSelectionCapAnyNumberQueues() {
        // Former 20 cap removed: 21, the whole
        // catalog, and far beyond all pass the gate.
        for count in [21, 100,
                      AureaConnectCatalog.items.count,
                      100_000] {
            XCTAssertEqual(
                AureaBulkAccountWizard.gate(
                    profile: okProfile, selectedCount: count,
                    consent: true, emergencyStopped: false),
                .readyPreparing, "count \(count)")
        }
        // Default listing is the whole catalog, not
        // a capped slice; paging limit still works.
        XCTAssertEqual(
            AureaBulkAccountWizard.selectableSites().count,
            AureaConnectCatalog.items.count)
        XCTAssertGreaterThan(
            AureaBulkAccountWizard.selectableSites().count, 20)
        XCTAssertEqual(
            AureaBulkAccountWizard.selectableCount(),
            AureaConnectCatalog.items.count)
    }

    func testQueueBatchesCoverEverySiteInOrder() {
        XCTAssertEqual(
            AureaBulkAccountWizard.queueBatches(count: 0), [])
        XCTAssertEqual(
            AureaBulkAccountWizard.queueBatches(
                count: 25, size: 10),
            [0..<10, 10..<20, 20..<25])
        let batches = AureaBulkAccountWizard.queueBatches(
            count: AureaConnectCatalog.items.count)
        XCTAssertEqual(
            batches.flatMap { Array($0) },
            Array(0..<AureaConnectCatalog.items.count))
        XCTAssertTrue(batches.allSatisfy {
            $0.count
                <= AureaBulkAccountWizard.queueBatchSize
        })
    }

    func testBrandLogosForWellKnownSites() {
        // Real bundled marks, same set as the
        // connector screen (277 logos).
        for id in ["gmail", "calendar", "drive",
                   "telegram", "github", "youtube"] {
            XCTAssertTrue(
                AureaBulkAccountWizard
                    .hasBrandLogo(connectorId: id), id)
            XCTAssertNotNil(
                AureaBulkAccountWizard.catalogById[id], id)
        }
        XCTAssertFalse(AureaBulkAccountWizard
            .hasBrandLogo(connectorId: "no-such-site"))
        XCTAssertGreaterThanOrEqual(
            AureaConnectLogos.count, 200)
        // Every selectable row resolves to a catalog
        // item, so every row can draw its logo tile
        // (brand mark or category symbol fallback).
        for site in AureaBulkAccountWizard
            .selectableSites(limit: 50) {
            XCTAssertNotNil(AureaBulkAccountWizard
                .catalogById[site.connectorId],
                site.connectorId)
        }
    }

    func testUserStepsNeverAutoPassed() {
        XCTAssertTrue(AureaBulkAccountWizard
            .userSteps(forCategory: "お金・ポイント")
            .contains(.identity))
        XCTAssertTrue(AureaBulkAccountWizard
            .userSteps(forCategory: "SNS・動画")
            .contains(.captcha))
        for category in ["仕事・会議", "買い物・生活"] {
            XCTAssertTrue(AureaBulkAccountWizard
                .userSteps(forCategory: category)
                .contains(.terms))
        }
    }

    func testSelectableSitesComeFromCatalog() {
        let sites = AureaBulkAccountWizard
            .selectableSites(limit: 10)
        XCTAssertEqual(sites.count, 10)
        XCTAssertTrue(sites.allSatisfy {
            $0.status == .waiting && !$0.vaultSaved
        })
        let found = AureaBulkAccountWizard
            .selectableSites(query: "GitHub")
        XCTAssertTrue(found.contains { $0.siteName == "GitHub" })
    }

    func testProgressLineUsesRealCounts() {
        XCTAssertEqual(
            AureaBulkAccountWizard.progressLine([]),
            "選択中のサイトは0件です。")
        let plans = [
            AureaBulkAccountWizard.SitePlan(
                connectorId: "a", siteName: "A",
                category: "仕事・会議",
                userSteps: [.terms], status: .userWait),
            AureaBulkAccountWizard.SitePlan(
                connectorId: "b", siteName: "B",
                category: "仕事・会議",
                userSteps: [.terms], status: .failed),
        ]
        XCTAssertEqual(
            AureaBulkAccountWizard.progressLine(plans),
            "全2件・完了0件・本人待ち1件・失敗1件")
        XCTAssertTrue(plans[0].statusLine.contains("本人待ち"))
        XCTAssertTrue(plans[0].statusLine.contains("規約同意"))
    }

    func testSequentialCurrentAndMarkStatus() {
        let plans = [
            AureaBulkAccountWizard.SitePlan(
                connectorId: "a", siteName: "A",
                category: "仕事・会議", userSteps: [.terms],
                status: .done, vaultSaved: true),
            AureaBulkAccountWizard.SitePlan(
                connectorId: "b", siteName: "B",
                category: "SNS・動画", userSteps: [.sms],
                status: .userWait, vaultSaved: true),
            AureaBulkAccountWizard.SitePlan(
                connectorId: "c", siteName: "C",
                category: "仕事・会議", userSteps: [.terms],
                status: .userWait, vaultSaved: true),
        ]
        XCTAssertEqual(
            AureaBulkAccountWizard.currentIndex(plans), 1)
        XCTAssertEqual(
            AureaBulkAccountWizard
                .currentPlan(plans)?.siteName, "B")
        XCTAssertTrue(AureaBulkAccountWizard
            .currentLine(plans).contains("2/3件目"))
        let afterDone = AureaBulkAccountWizard.markStatus(
            plans, connectorId: "b", next: .done)
        XCTAssertEqual(
            AureaBulkAccountWizard
                .currentPlan(afterDone)?.siteName, "C")
        XCTAssertEqual(
            AureaBulkAccountWizard.markStatus(
                afterDone, connectorId: "b", next: .failed),
            afterDone)
        let failed = AureaBulkAccountWizard.markStatus(
            plans, connectorId: "b", next: .failed)
        XCTAssertEqual(
            AureaBulkAccountWizard.markStatus(
                failed, connectorId: "b",
                next: .userWait)[1].status, .userWait)
    }

    func testCopyFieldsAndSearchCarryNoPassword() {
        let fields = AureaBulkAccountWizard
            .copyFields(okProfile)
        XCTAssertEqual(
            fields.map(\.label),
            ["表示名", "希望ID", "メール"])
        XCTAssertEqual(fields[1].value, "test_user1")
        XCTAssertEqual(
            AureaBulkAccountWizard
                .officialSearchQuery(siteName: "GitHub"),
            "GitHub 公式 新規登録")
        XCTAssertNotNil(AureaBulkAccountWizard
            .officialSearchURL(siteName: "GitHub"))
        XCTAssertTrue(AureaBulkAccountWizard
            .passwordCopyNote.contains("60秒"))
    }

    func testPlanRecordsRoundTripWithoutSecrets() {
        let catalog = AureaBulkAccountWizard
            .selectableSites(limit: 3)
        var plans = catalog
        plans[0].status = .done
        plans[0].vaultSaved = true
        plans[1].status = .userWait
        plans[1].vaultSaved = true
        plans[2].status = .userWait
        let encoded = AureaBulkAccountWizard
            .encodePlans(plans)
        XCTAssertFalse(encoded.contains("@"))
        let decoded = AureaBulkAccountWizard.decodePlans(
            encoded, catalog: catalog)
        XCTAssertEqual(decoded.count, plans.count)
        XCTAssertEqual(
            decoded.map(\.connectorId),
            plans.map(\.connectorId))
        XCTAssertEqual(
            decoded.map(\.status), plans.map(\.status))
        XCTAssertEqual(
            decoded.map(\.vaultSaved),
            plans.map(\.vaultSaved))
        XCTAssertEqual(
            AureaBulkAccountWizard.decodePlans(
                "nope|done|1\nbroken",
                catalog: catalog).count, 0)
        XCTAssertEqual(
            AureaBulkAccountWizard
                .decodePlans("").count, 0)
    }
}
