// Tests for AureaAutoAffiliate (2026-12-26):
// PR-first draft, sample link blocked, approval
// gate, emergency stop, no numbers without data.
import Foundation

expectEqual(AureaAutoAffiliate.labels.count, 16)
expectEqual(AureaAutoAffiliate.labels["ja"],
            "自動アフィリエイトプラン")
expect(AureaPreparingHub.item("auto_affiliate") != nil)
expectEqual(
    AureaPreparingHub.item("auto_affiliate")?.preparing,
    true)
expect(AureaAutoAffiliate.noGuarantee
    .contains("収益は保証されません"))

let sample = AureaAutoAffiliate.linkState(
    realLink: nil, signedIn: false)
expect(sample.isSample)
expect(sample.line.contains("準備中"))
expect(sample.line.contains("サンプル"))
let real = AureaAutoAffiliate.linkState(
    realLink: "https://aureaswap.com/ai?ref=ABC234",
    signedIn: true)
expect(!real.isSample)

let draft = AureaAutoAffiliate.makeDraft(
    topic: "使ってみた感想", link: real)!
expect(draft.hasPrefix("PR "))
expect(AureaAutoAffiliate.draftReasons(draft).isEmpty)
// PR label cannot be removed: share text re-adds it.
expect(AureaAutoAffiliate.shareText("感想だけ")
    .hasPrefix("PR "))
expect(AureaAutoAffiliate.shareText("【PR】感想")
    == "PR 感想")
expect(AureaAutoAffiliate.makeDraft(
    topic: "必ず稼げる方法", link: real) == nil)

expectEqual(AureaAutoAffiliate.shareGate(
    emergencyStopped: true, approved: true,
    link: real, draft: draft), .blockedEmergencyStop)
expectEqual(AureaAutoAffiliate.shareGate(
    emergencyStopped: false, approved: true,
    link: sample, draft: draft), .blockedSampleLink)
expectEqual(AureaAutoAffiliate.shareGate(
    emergencyStopped: false, approved: false,
    link: real, draft: draft), .blockedNoApproval)
expectEqual(AureaAutoAffiliate.shareGate(
    emergencyStopped: false, approved: true,
    link: real, draft: draft), .ready)
expect(AureaAutoAffiliate.gateNotice(
    .blockedEmergencyStop).contains("緊急停止中"))

// No real data: preparing line with no digits.
let noData = AureaAutoAffiliate.resultsLines(nil)
expect(noData[0].contains("準備中"))
expect(!noData[0].contains(where: \.isNumber))
let unavailable = AureaServiceHub.AffiliateState(
    available: false, directCount: 0, totalCount: 0,
    recordedByCurrency: [:], paidByCurrency: [:],
    thisMonthByCurrency: [:], clicks: nil,
    registrations: nil)
expectEqual(AureaAutoAffiliate.resultsLines(unavailable),
            noData)
var available = unavailable
available.available = true
expect(AureaAutoAffiliate.resultsLines(available)
    .contains { $0.contains("直紹介: 0人") })
