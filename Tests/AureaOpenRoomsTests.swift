// Tests for AureaOpenRooms (2026-12-26): room
// create / search / join / message gates, sample
// labelling, draft round-trip. Nothing sends.
import Foundation

expectEqual(AureaOpenRooms.categories.count, 8)
expectEqual(AureaOpenRooms.sampleRooms.count, 3)
expect(AureaOpenRooms.sampleRooms.allSatisfy(\.sample))
expect(AureaOpenRooms.note.contains("0件"))
expect(AureaOpenRooms.sampleLabel.contains("サンプル"))
expectEqual(AureaOpenRooms.labels.count, 16)
expect(AureaOpenRooms.labels.values.allSatisfy {
    $0.count == 6
})

expect(AureaOpenRooms.validateRoom(
    name: "AI部屋", description: "説明",
    category: "雑談") == nil)
expect(AureaOpenRooms.validateRoom(
    name: "あ", description: "", category: "雑談") != nil)
expect(AureaOpenRooms.validateRoom(
    name: String(repeating: "あ", count: 41),
    description: "", category: "雑談") != nil)
expect(AureaOpenRooms.validateRoom(
    name: "AI部屋",
    description: String(repeating: "あ", count: 201),
    category: "雑談") != nil)
expect(AureaOpenRooms.validateRoom(
    name: "AI部屋", description: "",
    category: "存在しない") != nil)

let searchAll = AureaOpenRooms.search(
    rooms: AureaOpenRooms.sampleRooms, query: "",
    category: nil)
expectEqual(searchAll.count, 2)
expect(searchAll.allSatisfy { $0.visibility == .public })
expectEqual(AureaOpenRooms.search(
    rooms: AureaOpenRooms.sampleRooms, query: "ゲーム",
    category: nil).count, 1)
expectEqual(AureaOpenRooms.search(
    rooms: AureaOpenRooms.sampleRooms, query: "",
    category: "AI・テクノロジー").count, 1)
expectEqual(AureaOpenRooms.search(
    rooms: AureaOpenRooms.sampleRooms, query: "近所",
    category: nil).count, 0)

let inviteRoom = AureaOpenRooms.sampleRooms.first {
    $0.visibility == .invite
}!
let publicRoom = AureaOpenRooms.sampleRooms.first {
    $0.visibility == .public
}!
expectEqual(AureaOpenRooms.joinGate(
    room: publicRoom, invited: true,
    emergencyStopped: true), .blockedEmergencyStop)
expectEqual(AureaOpenRooms.joinGate(
    room: inviteRoom, invited: false,
    emergencyStopped: false), .blockedInviteOnly)
expectEqual(AureaOpenRooms.joinGate(
    room: inviteRoom, invited: true,
    emergencyStopped: false), .readyPreparing)
expectEqual(AureaOpenRooms.messageGate(
    joined: true, confirmed: true,
    emergencyStopped: true), .blockedEmergencyStop)
expectEqual(AureaOpenRooms.messageGate(
    joined: false, confirmed: true,
    emergencyStopped: false), .blockedNotJoined)
expectEqual(AureaOpenRooms.messageGate(
    joined: true, confirmed: false,
    emergencyStopped: false), .blockedNoConfirm)
expectEqual(AureaOpenRooms.messageGate(
    joined: true, confirmed: true,
    emergencyStopped: false), .readyPreparing)
expectEqual(AureaOpenRooms.createGate(
    valid: false, emergencyStopped: false),
    .blockedInvalid)
expect(AureaOpenRooms.gateNotice(.readyPreparing)
    .contains("準備中"))

let draftRoom = AureaOpenRooms.Room(
    id: "draft_local", name: "テスト部屋",
    description: "説明\t改行\nあり", visibility: .invite,
    category: "趣味", sample: false)
let decodedDraft = AureaOpenRooms.decodeDraft(
    AureaOpenRooms.encodeDraft(draftRoom))!
expectEqual(decodedDraft.name, draftRoom.name)
expectEqual(decodedDraft.description,
            draftRoom.description)
expectEqual(decodedDraft.visibility, draftRoom.visibility)
expect(!decodedDraft.sample)
expect(AureaOpenRooms.decodeDraft("") == nil)

let openRoomHubIds = Set(AureaPreparingHub.items.map(\.id))
expect(!openRoomHubIds.contains("open_rooms"))
expectEqual(AureaOpenRooms.officialRooms.map(\.name),
    ["AUREA android AI", "AUREA iPhone AI", "AUREA Windows"])
expect(AureaOpenRooms.officialRooms.allSatisfy { !$0.sample && $0.visibility == .public })
