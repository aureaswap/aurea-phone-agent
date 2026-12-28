// Tests for the earn four (2026-12-27):
// talkCashback server-status parse, earnRoutes
// directory counts / hand-over mapping,
// freeBenefits sheet data (no sign-up without a
// real link, prohibited offer hidden) and
// copyRevenue proposal simulation. Measured live
// 2026-12-27: every backend here is still 準備中
// with granted false, so nothing may read as live.
import Foundation

// talkCashback: real status reply shape.
let preparingStatus = AureaTalkCashback
    .parseServerStatus(httpStatus: 200, json: [
        "status": "preparing",
        "granted_by_this_api": false,
        "subscription_live": false,
    ])
expect(preparingStatus != nil)
expectEqual(preparingStatus?.isLive, false)
expect(preparingStatus?.line.contains("準備中") == true)
// Missing flags never default to live.
let bareStatus = AureaTalkCashback
    .parseServerStatus(httpStatus: 200, json: [
        "status": "available",
    ])
expectEqual(bareStatus?.isLive, false)
let liveStatus = AureaTalkCashback
    .parseServerStatus(httpStatus: 200, json: [
        "status": "available",
        "granted_by_this_api": true,
        "subscription_live": true,
    ])
expectEqual(liveStatus?.isLive, true)
// Malformed / error replies stay nil.
expect(AureaTalkCashback.parseServerStatus(
    httpStatus: 401, json: ["status": "preparing"]) == nil)
expect(AureaTalkCashback.parseServerStatus(
    httpStatus: 200, json: [:]) == nil)
expectEqual(
    AureaTalkCashback.statusURL,
    "https://aureaswap.com/api/learning-cashback/status")

// earnRoutes: real counts and hand-over mapping.
expectEqual(AureaEarnRoutes.routes.count, 10)
expectEqual(AureaEarnRoutes.availableCount, 3)
expectEqual(AureaEarnRoutes.preparingCount, 7)
expect(AureaEarnRoutes.summaryLine.contains("利用可能3件"))
expect(AureaEarnRoutes.summaryLine.contains("準備中7件"))
expect(!AureaEarnRoutes.summaryLine.contains("稼げ"))
for route in AureaEarnRoutes.routes {
    expect(AureaEarnRoutes.menuItemId(for: route) != nil,
           route.id)
}
expectEqual(
    AureaEarnRoutes.menuItemId(
        for: AureaEarnRoutes.route("free_benefits")!),
    "freeBenefits")
expectEqual(
    AureaEarnRoutes.menuItemId(
        for: AureaEarnRoutes.route(
            "agent_copy_revenue")!),
    "copyRevenue")
// Preparing routes never execute, even approved;
// approval routes need approval; emergency stops all.
let talkRoute = AureaEarnRoutes.route("talk_cashback")!
expect(!AureaEarnRoutes.canExecute(
    talkRoute, approved: true, emergencyStopped: false))
let pointsRoute = AureaEarnRoutes.route("points_tasks")!
expect(AureaEarnRoutes.canExecute(
    pointsRoute, approved: false, emergencyStopped: false))
expect(!AureaEarnRoutes.canExecute(
    pointsRoute, approved: true, emergencyStopped: true))

// freeBenefits: prohibited hidden, no sign-up yet.
expectEqual(AureaFreeBenefits.displayOffers.count, 7)
expect(!AureaFreeBenefits.displayOffers.contains {
    $0.id == "uber_personal" })
expect(AureaFreeBenefits.displayOffers.allSatisfy {
    !AureaFreeBenefits.signUpShown($0) })
expect(AureaFreeBenefits.displayOffers.allSatisfy {
    AureaFreeBenefits.statusText($0)
        .contains("リンク未設定") })
expect(AureaFreeBenefits.summaryLine.contains("掲載 7件"))
expect(AureaFreeBenefits.summaryLine
    .contains("登録リンク設定済み 0件"))
expect(AureaFreeBenefits.note.contains("PR"))
expectEqual(AureaFreeBenefits.pageURL,
            "https://aureaswap.com/free-benefits")

// copyRevenue: proposals labelled, simulation sums.
expectEqual(AureaAgentCopyRevenue.proposalLines.count, 5)
expect(AureaAgentCopyRevenue.proposalLines
    .allSatisfy { $0.contains("提案") })
expect(AureaAgentCopyRevenue.note.contains("未確定"))
expectEqual(AureaAgentCopyRevenue.normalizedGross("100"), 100)
expectEqual(AureaAgentCopyRevenue.normalizedGross(" 0 "), 0)
expect(AureaAgentCopyRevenue.normalizedGross("") == nil)
expect(AureaAgentCopyRevenue.normalizedGross("-1") == nil)
expect(AureaAgentCopyRevenue.normalizedGross("1.5") == nil)
expect(AureaAgentCopyRevenue.normalizedGross("abc") == nil)
let sim = AureaAgentCopyRevenue.simulate(grossCredits: 100)
expectEqual(sim.distributable, 100)
expectEqual(sim.payouts.values.reduce(0, +), 50)
expectEqual(sim.platform, 50)
expectEqual(sim.platform
            + sim.payouts.values.reduce(0, +), 100)
let simZero = AureaAgentCopyRevenue.simulate(grossCredits: 0)
expectEqual(simZero.reason, "no_real_revenue")
expectEqual(simZero.platform, 0)
expect(AureaAgentCopyRevenue.reasonText("ok")
    .contains("試算"))

finish("AureaEarnFourTests")
