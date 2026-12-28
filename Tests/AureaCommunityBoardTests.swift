// Tests for communityTech / gallery / reviewsRevenue
// screens' Core (2026-12-27): draft review gate, gallery
// zero state, invite/share makers, review/copy rules,
// small-group revenue suppression. Nothing sends.
import Foundation

// communityTech drafts
expectEqual(AureaCommunityTech.samples.count, 2)
expect(AureaCommunityTech.samples.allSatisfy(\.sample))
expect(AureaCommunityTech.note.contains("0件"))
let goodDraft = AureaCommunityTech.makeDraft(
    id: "d1", title: "音声入力の直し方",
    description: "同音異義語を文脈で採点する手順の紹介です。",
    howTo: "候補を直前の文で採点して一番合うものを選びます。",
    link: "https://example.com/x", license: "MIT",
    author: "me", emergencyStopped: false)
expectEqual(goodDraft?.verdict, "publish")
let badDraft = AureaCommunityTech.makeDraft(
    id: "d2", title: "x", description: "短い",
    howTo: "短い", link: "http://example.com",
    license: "", author: "me", emergencyStopped: false)
expectEqual(badDraft?.verdict, "reject")
expect(AureaCommunityTech.makeDraft(
    id: "d3", title: "音声入力の直し方",
    description: "同音異義語を文脈で採点する手順の紹介です。",
    howTo: "候補を直前の文で採点して一番合うものを選びます。",
    link: "", license: "MIT", author: "me",
    emergencyStopped: true) == nil)
let roundTrip = AureaCommunityTech.decodeDrafts(
    AureaCommunityTech.encodeDrafts(
        [goodDraft].compactMap { $0 }))
expectEqual(roundTrip.count, 1)
expectEqual(roundTrip[0].id, "d1")
expectEqual(AureaCommunityTech.decodeDrafts("broken").count, 0)
expect(AureaCommunityTech.verdictLine("publish")
    .contains("準備中"))

// gallery zero state + makers
expectEqual(AureaCommunityGrowth.realWorks.count, 0)
expectEqual(AureaCommunityGrowth.gallery(
    AureaCommunityGrowth.realWorks).count, 0)
expect(AureaCommunityGrowth.todaysPick(
    AureaCommunityGrowth.realWorks, epochDay: 100) == nil)
expectEqual(AureaCommunityGrowth.inviteLink(code: "vert_1"),
            "https://aureaswap.com/?ref=vert_1")
expect(AureaCommunityGrowth.inviteLink(code: "a!") == nil)
expect(AureaCommunityGrowth.shareCard(title: "作品A") != nil)
expect(AureaCommunityGrowth.shareCard(
    title: "必ず稼げる作品") == nil)
expectEqual(AureaCommunityGrowth.eventJoin(
    joined: true, emergencyStopped: true, signedIn: true),
    "blocked_emergency_stop")

// reviews / copies / revenue rules
expectEqual(AureaReviewsRevenue.realSummary.reviews, 0)
expectEqual(AureaReviewsRevenue.realSummary.copies, 0)
expectEqual(AureaReviewsRevenue.realSummary.revenueCredits, 0)
expect(AureaReviewsRevenue.totalRevenueLine(
    AureaReviewsRevenue.realSummary)
    .contains("表示しません"))
var bigSummary = AureaReviewsRevenue.Summary()
bigSummary.creatorCount = 5
bigSummary.revenueCredits = 120
expect(AureaReviewsRevenue.totalRevenueLine(bigSummary)
    .contains("120"))
expect(AureaReviewsRevenue.canReview(
    agentCreatorId: "a", reviewerId: "b",
    alreadyReviewed: false, stars: 5,
    emergencyStopped: false))
expect(!AureaReviewsRevenue.canReview(
    agentCreatorId: "a", reviewerId: "a",
    alreadyReviewed: false, stars: 5,
    emergencyStopped: false))
expect(!AureaReviewsRevenue.canReview(
    agentCreatorId: "a", reviewerId: "b",
    alreadyReviewed: true, stars: 5,
    emergencyStopped: false))
expect(!AureaReviewsRevenue.canReview(
    agentCreatorId: "a", reviewerId: "b",
    alreadyReviewed: false, stars: 5,
    emergencyStopped: true))
expectEqual(AureaReviewsRevenue.countedCopies(
    copierIds: ["b", "b", "a", "c", ""], creatorId: "a"), 2)

// split calculator example: 1000 credits, 2 generations
// (proposal rates: creator 500 / lineage 100+100 /
// platform 300, as documented 2026-12-26).
let ancestor2 = AureaAgentCopyRevenue.Agent(
    agentId: "ancestor2", creatorId: "ancestor_creator2",
    parentAgentId: "ancestor1", published: true)
let ancestor1 = AureaAgentCopyRevenue.Agent(
    agentId: "ancestor1", creatorId: "ancestor_creator1",
    published: true)
let agent = AureaAgentCopyRevenue.Agent(
    agentId: "agent", creatorId: "creator",
    parentAgentId: "ancestor2", published: true)
let split = AureaAgentCopyRevenue.split(
    agent: agent,
    agents: ["ancestor1": ancestor1,
             "ancestor2": ancestor2],
    payerId: "payer", grossCredits: 1000)
expectEqual(split.payouts["creator"], 500)
expectEqual(split.payouts["ancestor_creator2"], 100)
expectEqual(split.payouts["ancestor_creator1"], 100)
expectEqual(split.platform, 300)
