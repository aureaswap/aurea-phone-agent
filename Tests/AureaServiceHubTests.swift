// Tests for AureaServiceHub (2026-12-26): real-data
// lines for points / check-in / orders / affiliate,
// site split, existing apply prices, 16 languages.
import Foundation

expectEqual(AureaServiceHub.labels.count, 16)
expect(AureaServiceHub.labels.values.allSatisfy {
    $0.count == 9
})
expectEqual(AureaServiceHub.labels["ja"]?.first, "サービス入口")

expect(AureaServiceHub.rewardsLines(nil)[0]
    .contains("読み込めませんでした"))
expect(AureaServiceHub.rewardsLines(
    AureaServiceHub.RewardsState(
        registered: false, points: nil, level: nil,
        totalXp: nil, nextLevelXp: nil,
        checkedInToday: false))[0].contains("未登録"))
let rewardLines = AureaServiceHub.rewardsLines(
    AureaServiceHub.RewardsState(
        registered: true, points: 120, level: 3,
        totalXp: 450, nextLevelXp: 600,
        checkedInToday: false))
expect(rewardLines.contains { $0.contains("120 pt") })
expect(rewardLines.contains { $0.contains("Lv 3") })
expect(rewardLines.contains { $0.contains("あと 150 EXP") })
expect(rewardLines.contains { $0.contains("まだです") })
let doneLines = AureaServiceHub.rewardsLines(
    AureaServiceHub.RewardsState(
        registered: true, points: 0, level: 1,
        totalXp: 0, nextLevelXp: 100,
        checkedInToday: true))
expect(doneLines.contains { $0.contains("0 pt") })
expect(doneLines.contains { $0.contains("受け取り済み") })

expect(AureaServiceHub.checkinResultLine(
    ok: true, message: nil, points: 10, xp: 5)
    .contains("+10 pt"))
expect(AureaServiceHub.checkinResultLine(
    ok: true, message: nil, points: 10, xp: 5)
    .contains("+5 EXP"))
expectEqual(AureaServiceHub.checkinResultLine(
    ok: false, message: "already_checked_in",
    points: nil, xp: nil),
    AureaServiceHub.checkinDoneToday)
expectEqual(AureaServiceHub.checkinResultLine(
    ok: false, message: "not_registered",
    points: nil, xp: nil),
    AureaServiceHub.notRegisteredLine)

let orders = [
    AureaServiceHub.OrderRow(
        listingId: "a", title: "商品A", price: 100,
        currency: "USDT", status: "completed",
        createdAt: "2026-12-20T00:00:00Z", received: true),
    AureaServiceHub.OrderRow(
        listingId: "a", title: "商品A", price: 50,
        currency: "USDT", status: "placed",
        createdAt: "2026-12-21T00:00:00Z", received: true),
    AureaServiceHub.OrderRow(
        listingId: "b", title: "仕事B", price: 200,
        currency: "USDT", status: "completed",
        createdAt: "2026-12-22T00:00:00Z", received: true),
    AureaServiceHub.OrderRow(
        listingId: "c", title: "不明C", price: 999,
        currency: "USDT", status: "completed",
        createdAt: "2026-12-23T00:00:00Z", received: true),
    AureaServiceHub.OrderRow(
        listingId: "a", title: "商品A", price: 30,
        currency: "USDT", status: "completed",
        createdAt: "2026-12-24T00:00:00Z", received: false),
]
let sites = ["a": "market", "b": "works"]
let market = AureaServiceHub.summarizeOrders(
    orders: orders, siteByListing: sites, site: "market")
expectEqual(market.receivedCount, 2)
expectEqual(market.placedCount, 1)
expectEqual(market.completedReceived, 1)
expectEqual(market.salesByCurrency["USDT"], 100)
let works = AureaServiceHub.summarizeOrders(
    orders: orders, siteByListing: sites, site: "works")
expectEqual(works.receivedCount, 1)
expectEqual(works.salesByCurrency["USDT"], 200)
let empty = AureaServiceHub.summarizeOrders(
    orders: [], siteByListing: sites, site: "market")
expect(AureaServiceHub.ordersLines(empty)
    .contains { $0.contains("0件") })
expect(AureaServiceHub.ordersLines(empty)
    .contains { $0.contains("売上（完了分）: 0") })

let zeroAffiliate = AureaServiceHub.AffiliateState(
    available: true, directCount: 0, totalCount: 0,
    recordedByCurrency: [:], paidByCurrency: [:],
    thisMonthByCurrency: [:], clicks: 0, registrations: 0)
expect(AureaServiceHub.affiliateLines(zeroAffiliate)
    .contains { $0.contains("直紹介: 0人") })
expect(AureaServiceHub.affiliateLines(zeroAffiliate)
    .contains { $0.contains("記録済み収益: 0") })
var unavailable = zeroAffiliate
unavailable.available = false
expect(AureaServiceHub.affiliateLines(unavailable)[0]
    .contains("まだ表示できません"))

expectEqual(AureaServiceHub.dedicatedPcPlans.count, 3)
expect(AureaServiceHub.dedicatedPcPlans[0].line
    .contains("初期$49"))
expect(AureaServiceHub.dedicatedPcPlans[2].line
    .contains("月$99"))
expect(AureaServiceHub.agentTeamPlan.line.contains("$4,980"))
expect(AureaServiceHub.validApplyInput(
    name: "名前", email: "a@example.com"))
expect(!AureaServiceHub.validApplyInput(
    name: "", email: "a@example.com"))
expect(!AureaServiceHub.validApplyInput(
    name: "名前", email: "not-an-email"))
let payload = AureaServiceHub.applyPayload(
    plan: AureaServiceHub.dedicatedPcPlans[0],
    name: " 名前 ", email: "a@example.com", notes: "メモ")
expectEqual(payload["service"] as? String, "dedicated_pc")
expectEqual(payload["plan"] as? String, "linux_min")
expectEqual(payload["applicant_name"] as? String, "名前")
expect(payload["status"] == nil)
expect(AureaServiceHub.applyNote.contains("課金は行われません"))

// Service entrances: live in-app items no longer
// carry 準備中; dedicated PC / agent team still do.
let entrances = Dictionary(uniqueKeysWithValues:
    AureaServiceEntrances.entries.map { ($0.name, $0) })
expectEqual(
    entrances["ポイント・EXP・チェックイン"]?.preparing, false)
expectEqual(entrances["チェックイン"]?.preparing, false)
expectEqual(
    entrances["Market 注文・売上"]?.preparing, false)
expectEqual(
    entrances["Works 注文・売上"]?.preparing, false)
expectEqual(
    entrances["アフィリエイト収益"]?.preparing, false)
expectEqual(entrances["専用PC"]?.preparing, true)
expectEqual(entrances["エージェントチーム"]?.preparing, true)
expectEqual(
    entrances["自動アフィリエイトプラン"]?.preparing, true)
