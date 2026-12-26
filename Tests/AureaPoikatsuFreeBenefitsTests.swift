// Tests for AureaPoikatsuLearning + AureaFreeBenefits (2026-12-26).
import Foundation

expectEqual(AureaPoikatsuLearning.tasks.count, 5)
expectEqual(AureaPoikatsuLearning.labels.count, 16)
var ps = AureaPoikatsuLearning.State()
expectEqual(AureaPoikatsuLearning.complete(
    &ps, taskId: "checkin", day: "2026-12-26").1, "not_joined")
ps.joined = true
expect(AureaPoikatsuLearning.complete(
    &ps, taskId: "checkin", day: "2026-12-26").0)
expectEqual(AureaPoikatsuLearning.complete(
    &ps, taskId: "checkin", day: "2026-12-26").1, "already_done")
expectEqual(AureaPoikatsuLearning.complete(
    &ps, taskId: "today_question", day: "2026-12-26",
    answer: "short").1, "too_short")
expect(AureaPoikatsuLearning.complete(
    &ps, taskId: "today_question", day: "2026-12-26",
    answer: "I cooked rice and miso soup today").0)
expectEqual(AureaPoikatsuLearning.complete(
    &ps, taskId: "teach_correction", day: "2026-12-26",
    answer: "I cooked rice and miso soup today").1, "duplicate")
expect(AureaPoikatsuLearning.complete(
    &ps, taskId: "checkin", day: "2026-12-27").0)
expectEqual(ps.streak, 2)
expect(AureaPoikatsuLearning.complete(
    &ps, taskId: "checkin", day: "2026-12-29").0)
expectEqual(ps.streak, 1)
expectEqual(AureaPoikatsuLearning.monthlyCompletions(ps, month: "2026-12"), 5)
expectEqual(AureaPoikatsuLearning.complete(
    &ps, taskId: "talk_session", day: "2026-12-29",
    emergencyStopped: true).1, "emergency_stopped")

expectEqual(AureaFreeBenefits.offers.count, 8)
expectEqual(AureaFreeBenefits.labels.count, 16)
expect(AureaFreeBenefits.offers.allSatisfy(\.preparing))
expect(AureaFreeBenefits.offers.allSatisfy {
    !AureaFreeBenefits.signUpShown($0) })
let uber = AureaFreeBenefits.offers.first { $0.id == "uber_personal" }!
expect(!AureaFreeBenefits.listable(uber))
let hubIds2 = Set(AureaPreparingHub.items.map(\.id))
expect(hubIds2.contains("poikatsu_learning"))
expect(hubIds2.contains("free_benefits"))
