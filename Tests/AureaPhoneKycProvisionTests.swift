import XCTest
@testable import AureaPhoneAgent
final class AureaPhoneKycProvisionTests: XCTestCase {
    func testPlansAndPrices() {
        XCTAssertEqual(AureaPhoneKycProvision.initialUSD, 9.80, accuracy: 0.001)
        XCTAssertEqual(AureaPhoneKycProvision.plans.first?.monthlyUSD ?? 0, 15.80, accuracy: 0.001)
        XCTAssertEqual(AureaPhoneKycProvision.Status.allCases.count, 4)
    }
    func testApplyNeedsConsent() {
        AureaPhoneKycProvision.status = .none
        XCTAssertFalse(AureaPhoneKycProvision.apply(country: "JP", consent: false))
        XCTAssertTrue(AureaPhoneKycProvision.apply(country: "JP", consent: true))
        XCTAssertEqual(AureaPhoneKycProvision.status, .verifying)
        AureaPhoneKycProvision.status = .none
    }
}
