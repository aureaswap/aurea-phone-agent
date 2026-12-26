import XCTest
@testable import AureaPhoneAgent

final class AureaAgentSmsNumberTests: XCTestCase {
    // Dummy numbers only — never a real line.
    private let dummy = "+81 90-0000-1234"
    private let dummyNormalized = "+819000001234"

    func testHonestPreparingState() {
        XCTAssertEqual(AureaAgentSmsNumber.title,
                       "エージェント専用番号（SMS）")
        XCTAssertEqual(AureaAgentSmsNumber.preparing,
                       "準備中")
        XCTAssertTrue(AureaAgentSmsNumber.note
            .contains("末尾4桁"))
        XCTAssertTrue(AureaAgentSmsNumber.note
            .contains("承認"))
        XCTAssertTrue(AureaAgentSmsNumber.smsCodeNote
            .contains("準備中"))
        XCTAssertTrue(AureaAgentSmsNumber.smsCodeNote
            .contains("承認"))
        XCTAssertEqual(AureaAgentSmsNumber.labels.count, 16)
        for (_, labels) in AureaAgentSmsNumber.labels {
            XCTAssertEqual(labels.count, 6)
            XCTAssertTrue(labels.allSatisfy {
                !$0.isEmpty
            })
        }
    }

    func testNormalizeAndValidate() {
        XCTAssertEqual(
            AureaAgentSmsNumber.normalize(dummy),
            dummyNormalized)
        XCTAssertEqual(
            AureaAgentSmsNumber.normalize(
                "０９０−００００−１２３４"),
            "09000001234")
        XCTAssertTrue(AureaAgentSmsNumber.isValid(dummy))
        XCTAssertTrue(
            AureaAgentSmsNumber.isValid("090-0000-1234"))
        XCTAssertTrue(
            AureaAgentSmsNumber.isValid("+1 202 555 0100"))
        for bad in ["", "123", "090-12",
                    "090-abcd-1234", "+012345678",
                    "phone-number", "+8190000012345678"] {
            XCTAssertFalse(
                AureaAgentSmsNumber.isValid(bad),
                "should be ng: \(bad)")
        }
    }

    func testMaskedShowsLastFourOnly() {
        let masked = AureaAgentSmsNumber.masked(dummy)
        XCTAssertEqual(masked, "•••• 1234")
        XCTAssertFalse(masked.contains("900000"))
        XCTAssertFalse(masked.contains("+81"))
        XCTAssertEqual(
            AureaAgentSmsNumber.masked("090-0000-9876"),
            "•••• 9876")
        XCTAssertEqual(AureaAgentSmsNumber.masked("12"),
                       "••••")
    }

    func testNoFillWithoutApproval() {
        XCTAssertNil(AureaAgentSmsNumber.valueForForm(
            approved: false, saved: dummy,
            emergencyStopped: false))
        XCTAssertEqual(
            AureaAgentSmsNumber.fillDecision(
                approved: false, saved: dummy,
                emergencyStopped: false),
            .denyNoApproval)
        XCTAssertEqual(AureaAgentSmsNumber.valueForForm(
            approved: true, saved: dummy,
            emergencyStopped: false), dummyNormalized)
        XCTAssertNil(AureaAgentSmsNumber.valueForForm(
            approved: true, saved: dummy,
            emergencyStopped: true))
        XCTAssertNil(AureaAgentSmsNumber.valueForForm(
            approved: true, saved: nil,
            emergencyStopped: false))
        XCTAssertNil(AureaAgentSmsNumber.valueForForm(
            approved: true, saved: "not-a-number",
            emergencyStopped: false))
    }

    func testOfferOnlyWhenSavedAndNotStopped() {
        XCTAssertTrue(AureaAgentSmsNumber.canOffer(
            saved: dummy, emergencyStopped: false))
        XCTAssertFalse(AureaAgentSmsNumber.canOffer(
            saved: dummy, emergencyStopped: true))
        XCTAssertFalse(AureaAgentSmsNumber.canOffer(
            saved: nil, emergencyStopped: false))
        XCTAssertFalse(AureaAgentSmsNumber.canOffer(
            saved: "123", emergencyStopped: false))
    }

    func testSmsCodeReceiverStaysPreparing() {
        // No real line yet: even with approval the
        // code is never auto-filled today.
        XCTAssertEqual(
            AureaAgentSmsNumber.smsCodeDecision(
                approved: true, emergencyStopped: false),
            .denyPreparing)
        XCTAssertEqual(
            AureaAgentSmsNumber.smsCodeDecision(
                approved: false, emergencyStopped: false),
            .denyNoApproval)
        XCTAssertEqual(
            AureaAgentSmsNumber.smsCodeDecision(
                approved: true, emergencyStopped: true),
            .denyEmergencyStop)
    }
}
