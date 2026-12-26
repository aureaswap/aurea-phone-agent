import Foundation

// AUREA Dive build 107 phone desk: catalog, USD copy,
// preparing gate and screen flow. No dial/charge here.

expectEqual(AureaPhoneDesk.brandName, "AUREA Dive")
expectEqual(AureaPhoneDesk.brandBadge, "DIVE")
expectEqual(AureaPhoneDesk.countries.count, 11)
expectEqual(AureaPhoneDesk.country(id: "JP")?.monthlyUSD,
            15.80)
expectEqual(AureaPhoneDesk.country(id: "JP")?.dialCode,
            "+81")
expect(AureaPhoneDesk.country(id: "KR")?.preparing
       == true)
expectEqual(AureaPhoneDesk.countries
                .filter { $0.preparing }.count, 3)
expectEqual(AureaPhoneDesk.usd(15.8), "$15.80")
expectEqual(AureaPhoneDesk.monthlyLine(
                AureaPhoneDesk.country(id: "JP")!),
            "月額 $15.80・初期 $9.80")
expectEqual(AureaPhoneDesk.monthlyLine(
                AureaPhoneDesk.country(id: "KR")!),
            "準備中")
expect(AureaPhoneDesk.callLine().contains("1.0クレジット"))
expectEqual(AureaPhoneDesk.setupUSD, 9.80)
expectEqual(AureaPhoneDesk.callCredits, 1.0)
expectEqual(AureaPhoneDesk.country(id: "US")?.monthlyUSD, 5.80)
expectEqual(AureaPhoneDesk.country(id: "CA")?.monthlyUSD, 5.80)
expectEqual(AureaPhoneDesk.country(id: "GB")?.monthlyUSD, 9.80)
expectEqual(AureaPhoneDesk.country(id: "AU")?.monthlyUSD, 9.80)
expectEqual(AureaPhoneDesk.country(id: "MX")?.monthlyUSD, 25.80)
expectEqual(AureaPhoneDesk.country(id: "BR")?.monthlyUSD, 39.80)
expectEqual(AureaPhoneDesk.country(id: "HK")?.monthlyUSD, 39.80)
expect(AureaPhoneDesk.country(id: "DE")?.preparing == true)
expect(AureaPhoneDesk.country(id: "FR")?.preparing == true)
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

// 電話の形4つ (準備中): honest forms only.
expectEqual(AureaPhoneDesk.callModes.map { $0.id },
            ["own_device", "forwarding",
             "verified_caller_id", "dedicated"])
expect(AureaPhoneDesk.callModeLead.contains("なりすまし防止"))
expect(AureaPhoneDesk.callModes[0].body.contains("本人がタップ"))
expect(AureaPhoneDesk.callModes[1].body.contains("通信会社側"))
expect(AureaPhoneDesk.callModes[2].body.contains("持ち主確認"))
expect(AureaPhoneDesk.callModes[3].body.contains("1.0クレジット"))
expectEqual(AureaPhoneDesk.callMode(id: nil).id, "dedicated")
expectEqual(AureaPhoneDesk.callMode(id: "x").id, "dedicated")
expectEqual(AureaPhoneDesk.callMode(id: "forwarding").id,
            "forwarding")
expect(AureaPhoneDesk.callModeNote.contains("課金もされません"))
expect(!AureaPhoneDesk.callModes
    .map { $0.title + $0.sub + $0.body + $0.guide }
    .joined().contains("¥"))
expect(!AureaPhoneDesk.callModes
    .map { $0.title + $0.sub + $0.body + $0.guide }
    .joined().contains("原価"))
