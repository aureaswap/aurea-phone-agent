import Foundation

// AUREA Dive build 107 phone desk: catalog, USD copy,
// preparing gate and screen flow. No dial/charge here.

expectEqual(AureaPhoneDesk.brandName, "AUREA Dive")
expectEqual(AureaPhoneDesk.brandBadge, "DIVE")
expectEqual(AureaPhoneDesk.countries.count, 9)
expectEqual(AureaPhoneDesk.country(id: "JP")?.monthlyUSD,
            7.90)
expectEqual(AureaPhoneDesk.country(id: "JP")?.dialCode,
            "+81")
expect(AureaPhoneDesk.country(id: "KR")?.preparing
       == true)
expectEqual(AureaPhoneDesk.countries
                .filter { $0.preparing }.count, 1)
expectEqual(AureaPhoneDesk.usd(7.9), "$7.90")
expectEqual(AureaPhoneDesk.monthlyLine(
                AureaPhoneDesk.country(id: "JP")!),
            "月額 $7.90・初期 $4.90")
expectEqual(AureaPhoneDesk.monthlyLine(
                AureaPhoneDesk.country(id: "KR")!),
            "準備中")
expect(AureaPhoneDesk.callLine().contains("0.5クレジット"))
expect(!AureaPhoneDesk.countryNote.contains("¥"))
expectEqual(AureaPhoneDesk.unknownDash(nil), "—")
expectEqual(AureaPhoneDesk.unknownDash(""), "—")
expectEqual(AureaPhoneDesk.unknownDash("12分"), "12分")
expectEqual(AureaPhoneDesk.Screen.allCases.count, 4)
expectEqual(AureaPhoneDesk.next(after: .login,
                                country: nil), .country)
expectEqual(AureaPhoneDesk.next(after: .country,
                                country: nil), .country)
expectEqual(AureaPhoneDesk.next(
                after: .country,
                country: AureaPhoneDesk.country(id: "KR")),
            .country)
expectEqual(AureaPhoneDesk.next(
                after: .country,
                country: AureaPhoneDesk.country(id: "JP")),
            .verify)
expectEqual(AureaPhoneDesk.next(after: .verify,
                                country: nil), .myPage)
