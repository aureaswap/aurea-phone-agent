// Tests for AureaGpuSharing (2026-12-26): peer-to-peer
// GPU lending market is the headline, dedicated-PC /
// cloud-Windows auxiliary, reviews exclude self-dealing,
// application -> approval never executes, 16 languages.
import Foundation

expectEqual(AureaGpuSharing.label, "みんなのGPU貸し借り市場")
expectEqual(
    AureaGpuSharing.sections.map(\.name),
    ["提供者一覧", "借りる申込", "提供者の承認",
     "隔離実行", "分配", "レビュー・実績"])
expectEqual(AureaGpuSharing.auxiliary,
            ["専用PC（補助）", "クラウドWindows（補助）"])
expect(AureaGpuSharing.auxiliaryNote.contains("補助"))
expect(AureaGpuSharing.note.contains("ユーザー同士"))
expect(AureaGpuSharing.note.contains("提供者0人"))
expect(AureaGpuSharing.note.contains("収益の約束・保証はありません"))
expect(AureaGpuSharing.sampleLabel.contains("サンプル"))
expectEqual(AureaGpuSharing.realProviders, 0)
expectEqual(AureaGpuSharing.realJobs, 0)
expectEqual(AureaGpuSharing.realReviews, 0)

// Gates: emergency stop first, best case is preparing.
expectEqual(AureaGpuSharing.gate(
    kind: "image_gen", sandbox: true, networkEgress: false,
    secretsPresent: false, selfDealing: false,
    providerApproved: true, emergencyStopped: true),
    .blockedEmergencyStop)
expectEqual(AureaGpuSharing.gate(
    kind: "shell", sandbox: true, networkEgress: false,
    secretsPresent: false, selfDealing: false,
    providerApproved: true, emergencyStopped: false),
    .blockedKind)
expectEqual(AureaGpuSharing.gate(
    kind: "image_gen", sandbox: false, networkEgress: false,
    secretsPresent: false, selfDealing: false,
    providerApproved: true, emergencyStopped: false),
    .blockedIsolation)
expectEqual(AureaGpuSharing.gate(
    kind: "image_gen", sandbox: true, networkEgress: false,
    secretsPresent: false, selfDealing: true,
    providerApproved: true, emergencyStopped: false),
    .blockedSelfDealing)
expectEqual(AureaGpuSharing.gate(
    kind: "image_gen", sandbox: true, networkEgress: false,
    secretsPresent: false, selfDealing: false,
    providerApproved: false, emergencyStopped: false),
    .waitingProviderApproval)
expectEqual(AureaGpuSharing.gate(
    kind: "image_gen", sandbox: true, networkEgress: false,
    secretsPresent: false, selfDealing: false,
    providerApproved: true, emergencyStopped: false),
    .readyPreparing)
expectEqual(AureaGpuSharing.providerPayout(
    paidCredits: 10, refundedCredits: 0, selfDealing: false), 7)
expectEqual(AureaGpuSharing.providerPayout(
    paidCredits: 10, refundedCredits: 0, selfDealing: true), 0)

// Reviews: self / unfinished / invalid never count.
let reviews = [
    AureaGpuSharing.Review(renterId: "u2", providerId: "u1",
                           rating: 5, jobCompleted: true),
    AureaGpuSharing.Review(renterId: "u3", providerId: "u1",
                           rating: 3, jobCompleted: true),
    AureaGpuSharing.Review(renterId: "u1", providerId: "u1",
                           rating: 5, jobCompleted: true),
    AureaGpuSharing.Review(renterId: "u4", providerId: "u1",
                           rating: 5, jobCompleted: false),
    AureaGpuSharing.Review(renterId: "u5", providerId: "u1",
                           rating: 9, jobCompleted: true),
]
let record = AureaGpuSharing.trackRecord(
    providerId: "u1",
    completedJobsByRenter: ["u2", "u3", "u1"],
    reviews: reviews)
expectEqual(record.completedJobs, 2)
expectEqual(record.reviewCount, 2)
expectEqual(record.averageRating, 4)
expect(record.line.contains("レビュー2件"))
expectEqual(AureaGpuSharing.realTrackRecord.completedJobs, 0)
expectEqual(AureaGpuSharing.realTrackRecord.reviewCount, 0)
expect(AureaGpuSharing.realTrackRecord.averageRating == nil)
expect(AureaGpuSharing.realTrackRecord.line
    .contains("実績はまだありません"))

// Application flow: apply -> approval, never executes.
expectEqual(AureaGpuSharing.applicationState(
    renterId: "u2", providerId: "u1", kind: "image_gen",
    providerDecision: nil, emergencyStopped: false),
    .waitingApproval)
expectEqual(AureaGpuSharing.applicationState(
    renterId: "u2", providerId: "u1", kind: "image_gen",
    providerDecision: true, emergencyStopped: false),
    .approvedPreparing)
expectEqual(AureaGpuSharing.applicationState(
    renterId: "u2", providerId: "u1", kind: "image_gen",
    providerDecision: false, emergencyStopped: false),
    .declined)
expectEqual(AureaGpuSharing.applicationState(
    renterId: "u1", providerId: "u1", kind: "image_gen",
    providerDecision: true, emergencyStopped: false),
    .blocked)
expectEqual(AureaGpuSharing.applicationState(
    renterId: "u2", providerId: "u1", kind: "mining",
    providerDecision: true, emergencyStopped: false),
    .blocked)
expectEqual(AureaGpuSharing.applicationState(
    renterId: "u2", providerId: "u1", kind: "image_gen",
    providerDecision: true, emergencyStopped: true),
    .blocked)
expect(AureaGpuSharing.ApplicationState.approvedPreparing.label
    .contains("実行しません"))

expectEqual(AureaGpuSharing.labels.count, 16)
expectEqual(
    Set(AureaGpuSharing.labels.keys),
    ["en", "ja", "zh-cn", "zh-tw", "ko", "es", "fr",
     "de", "pt", "ru", "ar", "hi", "id", "vi", "th",
     "tr"])
expect(AureaGpuSharing.labels.values.allSatisfy {
    $0.count == 7 && $0.allSatisfy { !$0.isEmpty }
})
expectEqual(AureaGpuSharing.labels["ja"]?.first,
            "みんなのGPU貸し借り市場")

let gpuHubItem = AureaPreparingHub.item("gpu_sharing")!
expectEqual(gpuHubItem.label, "みんなのGPU貸し借り市場")
expectEqual(AureaPreparingHub.items.count, 46)
expect(AureaPreparingHub.items.allSatisfy(\.preparing))
