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
            XCTAssertEqual(labels.count, 7)
        }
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
                profile: okProfile,
                selectedCount:
                    AureaBulkAccountWizard.maxSelect + 1,
                consent: true, emergencyStopped: false),
            .blockedTooMany)
        XCTAssertEqual(
            AureaBulkAccountWizard.gate(
                profile: okProfile, selectedCount: 3,
                consent: true, emergencyStopped: false),
            .readyPreparing)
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
}
