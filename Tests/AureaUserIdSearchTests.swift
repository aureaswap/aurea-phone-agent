// Tests for AureaUserIdSearch (2026-12-26): ID
// validation, exact ID search, opt-in phone search,
// request gates, sample labelling. Nothing sends.
import Foundation

expectEqual(AureaUserIdSearch.samplePeople.count, 3)
expect(AureaUserIdSearch.samplePeople.allSatisfy(\.sample))
expect(AureaUserIdSearch.samplePeople.allSatisfy {
    $0.phoneHash.isEmpty
})
expect(AureaUserIdSearch.note.contains("0件"))
expect(AureaUserIdSearch.phoneNote.contains("既定はOFF"))
expect(AureaUserIdSearch.phoneNote
    .contains("一括アップロードはしません"))
expectEqual(AureaUserIdSearch.labels.count, 16)
expect(AureaUserIdSearch.labels.values.allSatisfy {
    $0.count == 6
})

expect(AureaUserIdSearch.validateUserId("vert_friend1") == nil)
expect(AureaUserIdSearch.validateUserId("@Sample_User_A") == nil)
expect(AureaUserIdSearch.validateUserId("abc") != nil)
expect(AureaUserIdSearch.validateUserId(
    String(repeating: "a", count: 21)) != nil)
expect(AureaUserIdSearch.validateUserId("あいうえ") != nil)
expect(AureaUserIdSearch.validateUserId("a-b_c") != nil)
expect(AureaUserIdSearch.validateUserId("_abcd") != nil)
expect(AureaUserIdSearch.validateUserId("abcd_") != nil)
expect(AureaUserIdSearch.validateUserId("aurea") != nil)
expectEqual(AureaUserIdSearch.normalizeId(" @Sample_User_A "),
            "sample_user_a")

expect(AureaUserIdSearch.canChangeId(
    lastChangedEpochDay: 0, todayEpochDay: 100))
expect(!AureaUserIdSearch.canChangeId(
    lastChangedEpochDay: 100, todayEpochDay: 129))
expect(AureaUserIdSearch.canChangeId(
    lastChangedEpochDay: 100, todayEpochDay: 130))
expectEqual(AureaUserIdSearch.daysUntilChange(
    lastChangedEpochDay: 100, todayEpochDay: 129), 1)

expectEqual(AureaUserIdSearch.searchById(
    people: AureaUserIdSearch.samplePeople,
    rawQuery: "sample_user_a").count, 1)
expectEqual(AureaUserIdSearch.searchById(
    people: AureaUserIdSearch.samplePeople,
    rawQuery: "@SAMPLE_USER_B").count, 1)
expectEqual(AureaUserIdSearch.searchById(
    people: AureaUserIdSearch.samplePeople,
    rawQuery: "sample_user").count, 0)
expectEqual(AureaUserIdSearch.searchById(
    people: AureaUserIdSearch.samplePeople,
    rawQuery: "nobody_here").count, 0)

expectEqual(AureaUserIdSearch.normalizePhone(
    "+81 90-1234-5678"), "09012345678")
expect(AureaUserIdSearch.validatePhone("090-1234-5678") == nil)
expect(AureaUserIdSearch.validatePhone("123") != nil)
expectEqual(AureaUserIdSearch.searchByPhoneHash(
    people: AureaUserIdSearch.samplePeople,
    phoneHash: "anyhash").count, 0)
let phoneDir = [
    AureaUserIdSearch.Person(
        userId: "user_on", displayName: "ON",
        sample: false, phoneSearchOptIn: true,
        phoneHash: "h1"),
    AureaUserIdSearch.Person(
        userId: "user_off", displayName: "OFF",
        sample: false, phoneSearchOptIn: false,
        phoneHash: "h1"),
]
let phoneFound = AureaUserIdSearch.searchByPhoneHash(
    people: phoneDir, phoneHash: "h1")
expectEqual(phoneFound.count, 1)
expectEqual(phoneFound[0].userId, "user_on")

let targetPerson = AureaUserIdSearch.samplePeople[0]
expectEqual(AureaUserIdSearch.requestGate(
    target: targetPerson, ownUserId: "me_id",
    blocked: [], requested: [],
    emergencyStopped: true), .blockedEmergencyStop)
expectEqual(AureaUserIdSearch.requestGate(
    target: targetPerson, ownUserId: "sample_user_a",
    blocked: [], requested: [],
    emergencyStopped: false), .blockedSelf)
expectEqual(AureaUserIdSearch.requestGate(
    target: targetPerson, ownUserId: "me_id",
    blocked: ["sample_user_a"], requested: [],
    emergencyStopped: false), .blockedBlockedPerson)
expectEqual(AureaUserIdSearch.requestGate(
    target: targetPerson, ownUserId: "me_id",
    blocked: [], requested: ["sample_user_a"],
    emergencyStopped: false), .blockedAlreadyRequested)
expectEqual(AureaUserIdSearch.requestGate(
    target: targetPerson, ownUserId: "me_id",
    blocked: [], requested: [],
    emergencyStopped: false), .readyPreparing)
expectEqual(AureaUserIdSearch.setIdGate(
    valid: true, changeAllowed: false,
    emergencyStopped: false), .blockedChangeTooSoon)
expect(AureaUserIdSearch.gateNotice(.readyPreparing)
    .contains("準備中"))

let userIdHubIds = Set(AureaPreparingHub.items.map(\.id))
expect(userIdHubIds.contains("user_id_search"))
expectEqual(AureaPreparingHub.items.count, 46)
