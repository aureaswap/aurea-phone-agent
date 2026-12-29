// オープンチャット（部屋）in-app screen.
// Live card (2026-12-29, Android parity): room_list
// official 3 rooms + room_join + room_message_send
// via /api/dive-social, signed-in only. Below,
// sample rooms stay labelled サンプル and a created
// room is an on-device draft only (準備中).
import SwiftUI

struct AureaOpenRoomsView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil
    @State private var query = ""
    @State private var filterCategory: String? = nil
    @State private var selected: AureaOpenRooms.Room? = nil
    @State private var draft: AureaOpenRooms.Room? =
        AureaOpenRooms.decodeDraft(
            UserDefaults.standard.string(
                forKey: "aurea_open_rooms_draft") ?? "")
    @State private var joined: Set<String> = Set(
        UserDefaults.standard.stringArray(
            forKey: "aurea_open_rooms_joined") ?? [])
    @State private var blocked: Set<String> = Set(
        UserDefaults.standard.stringArray(
            forKey: "aurea_open_rooms_blocked") ?? [])
    @State private var strangerLimit: Bool =
        UserDefaults.standard.object(
            forKey: "aurea_open_rooms_stranger_limit")
            as? Bool ?? true
    @State private var newName = ""
    @State private var newDescription = ""
    @State private var newCategory =
        AureaOpenRooms.categories[0]
    @State private var newVisibility:
        AureaOpenRooms.Visibility = .public
    @State private var composer = ""
    @State private var messageSounds: Bool =
        AureaMessageSounds.enabled
    @State private var liveStatus =
        "「公式部屋を読み込む」で実データを取得します。"
        + "未ログインの間は部屋名だけ表示します。"
    @State private var liveRooms:
        [(id: String, name: String, desc: String)] = []
    @State private var liveRoomId = ""
    @State private var liveRoomName = ""
    @State private var liveBody = ""

    private var allRooms: [AureaOpenRooms.Room] {
        AureaOpenRooms.officialRooms + AureaOpenRooms.sampleRooms + [draft].compactMap { $0 }
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Image("VertFace")
                            .resizable().scaledToFill()
                            .frame(width: 36, height: 36)
                            .clipShape(Circle())
                            .overlay(Circle().strokeBorder(
                                Aurea.gold, lineWidth: 1.5))
                            .accessibilityHidden(true)
                        Text(AureaOpenRooms.title)
                            .font(.system(size: 22,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    AureaPosterCard(
                        imageName: "poster_open_chat",
                        label: "オープンチャットの公式キャラクター集合ポスター")
                    Text(AureaOpenRooms.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaOpenRooms.sampleLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Aurea.gold)
                    Text(AureaOpenRooms.inviteSearchNote)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)

                    liveSection
                    listSection
                    roomSection
                    createSection
                    safetySection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaOpenRooms.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .alert("お知らせ", isPresented: Binding(
                get: { notice != nil },
                set: { if !$0 { notice = nil } })) {
                Button("閉じる", role: .cancel) {
                    notice = nil
                }
            } message: {
                Text(notice ?? "")
            }
        }
    }


    // MARK: - Live dive-social (2026-12-29)

    private var liveSection: some View {
        section("公式部屋（参加・投稿）") {
            Text("公式部屋は3つです。参加と投稿にはログインが必要です。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Text(emergencyStopped
                 ? "緊急停止中です。送信しません。"
                 : liveStatus)
                .font(.system(size: 14))
                .foregroundStyle(Aurea.gold)
            Button("公式部屋を読み込む") {
                Task { await loadLiveRooms() }
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            ForEach(liveRooms, id: \.id) { room in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(room.name)
                            .font(.system(size: 16,
                                          weight: .semibold))
                            .foregroundStyle(.white)
                        Spacer()
                        Text("公式")
                            .font(.system(size: 11,
                                          weight: .bold))
                            .foregroundStyle(Aurea.gold)
                    }
                    Text(room.desc)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                    Button(liveRoomId == room.id
                           ? "参加中（投稿先）"
                           : "参加して投稿先にする") {
                        Task { await joinLiveRoom(room) }
                    }
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                }
            }
            Text("投稿先: " + (liveRoomName.isEmpty
                               ? "未選択" : liveRoomName))
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            TextField("メッセージ（1000文字まで）",
                      text: $liveBody)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
            Button("公式部屋へ投稿する") {
                Task { await sendLiveRoom() }
            }
            .frame(maxWidth: .infinity, minHeight: 48)
        }
    }

    private func socialError(
        _ reply: [String: Any]
    ) -> String? {
        switch reply["error"] as? String {
        case nil: return nil
        case "not_signed_in":
            return "ログインが必要です。"
                + "サインインしてから開き直してください。"
        case "dive_social_preparing":
            return "実配線は準備中です。"
        case "room_not_found":
            return "部屋が見つかりませんでした。"
        case "invite_required":
            return "招待制の部屋です。招待が必要です。"
        case "not_a_member":
            return "先にこの部屋へ参加してください。"
        case "invalid_body":
            return "投稿の内容を確認してください（1〜1000文字）。"
        case "secret_not_allowed":
            return "秘密情報らしい内容は投稿できません。"
        case "profile_required":
            return "先にユーザーID・検索で自分のIDを決めてください。"
        case "message_rate_limited", "room_rate_limited":
            return "操作が多すぎます。少し待ってください。"
        default:
            return "できませんでした。時間をおいて試してください。"
        }
    }

    private func loadLiveRooms() async {
        liveStatus = "読み込んでいます…"
        let reply = await AureaServerClient().diveSocial(
            ["action": "room_list", "query": "",
             "category": ""])
        if let error = socialError(reply) {
            liveStatus = error
            return
        }
        let rows = reply["rooms"] as? [[String: Any]] ?? []
        liveRooms = rows.compactMap { row in
            guard let id = row["id"] as? String,
                  let name = row["name"] as? String
            else { return nil }
            return (id: id, name: name,
                    desc: row["description"] as? String
                        ?? "")
        }
        liveStatus = liveRooms.isEmpty
            ? "部屋一覧を取得できませんでした。"
            : "公式部屋\(liveRooms.count)件を読み込みました。"
    }

    private func joinLiveRoom(
        _ room: (id: String, name: String, desc: String)
    ) async {
        if emergencyStopped {
            liveStatus = "緊急停止中です。送信しません。"
            return
        }
        let reply = await AureaServerClient().diveSocial(
            ["action": "room_join", "room_id": room.id])
        if let error = socialError(reply) {
            liveStatus = error
            return
        }
        liveRoomId = room.id
        liveRoomName = room.name
        liveStatus = room.name + "に参加しました。"
    }

    private func sendLiveRoom() async {
        if emergencyStopped {
            liveStatus = "緊急停止中です。送信しません。"
            return
        }
        if liveRoomId.isEmpty {
            liveStatus = "先に公式部屋へ参加してください。"
            return
        }
        if liveBody.isEmpty || liveBody.count > 1000 {
            liveStatus =
                "投稿は1〜1000文字で入力してください。"
            return
        }
        let reply = await AureaServerClient().diveSocial(
            ["action": "room_message_send",
             "room_id": liveRoomId, "body": liveBody])
        if let error = socialError(reply) {
            liveStatus = error
            return
        }
        liveBody = ""
        liveStatus = liveRoomName + "へ投稿しました。"
    }

    private var listSection: some View {
        section("部屋一覧・検索") {
            TextField("部屋を検索（名前・説明・カテゴリ）",
                      text: $query)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    chip("すべて", on: filterCategory == nil) {
                        filterCategory = nil
                    }
                    ForEach(AureaOpenRooms.categories,
                            id: \.self) { c in
                        chip(c, on: filterCategory == c) {
                            filterCategory = c
                        }
                    }
                }
            }
            let results = AureaOpenRooms.search(
                rooms: allRooms, query: query,
                category: filterCategory)
            Text("実在の部屋は0件です。検索結果 \(results.count)件は"
                 + "サンプル／下書きです（招待制は検索に出ません）。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            if results.isEmpty {
                Text("見つかりませんでした。")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ForEach(results) { room in
                Button { selected = room } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        if let poster = posterName(room.id) {
                            AureaPosterCard(
                                imageName: poster,
                                label: room.name + "のポスター",
                                height: 132)
                        }
                        HStack {
                            Text(room.name)
                                .font(.system(
                                    size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Text(joined.contains(room.id)
                                 ? "参加中"
                                 : (room.sample
                                    ? "サンプル" : "公式"))
                                .font(.system(size: 11,
                                              weight: .bold))
                                .foregroundStyle(Aurea.gold)
                        }
                        Text(room.category + "／"
                             + room.visibility.label
                             + (room.sample ? "／サンプル"
                                : "／この端末の下書き"))
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.gold)
                        Text(room.description)
                            .font(.system(size: 14))
                            .foregroundStyle(Aurea.muted)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity,
                           alignment: .leading)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }
            if let invite = AureaOpenRooms.sampleRooms.first(
                where: { $0.visibility == .invite }) {
                chip("招待制の見本を開く（サンプル）", on: false) {
                    selected = invite
                }
            }
        }
    }

    private func posterName(_ roomId: String) -> String? {
        switch roomId {
        case "official_android_ai": return "poster_room_android"
        case "official_iphone_ai": return "poster_room_iphone"
        case "official_windows": return "poster_room_windows"
        default: return nil
        }
    }

    private var roomSection: some View {
        section("部屋の中") {
            if let room = selected {
                Text(room.name)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                Text(room.category + "／"
                     + room.visibility.label
                     + (room.sample ? "／サンプル"
                        : "／この端末の下書き"))
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.gold)
                Text(room.description)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
                Button(joined.contains(room.id)
                       ? "退出する" : "参加する（準備中）") {
                    toggleJoin(room)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                Text("参加者")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                Text("実在の参加者はまだ0人です。下はサンプル表示です。")
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.muted)
                ForEach(AureaOpenRooms.sampleParticipants,
                        id: \.self) { p in
                    HStack(spacing: 6) {
                        Text(p + (blocked.contains(p)
                                  ? "（ブロック中）" : ""))
                            .font(.system(size: 15))
                            .foregroundStyle(.white)
                        Spacer()
                        chip("通報", on: false) {
                            notice = "理由: "
                                + AureaOpenRooms.reportReasons
                                    .joined(separator: "／")
                                + "。実配線が終わるまで通報は送信しません。"
                        }
                        chip(blocked.contains(p)
                             ? "ブロック解除" : "ブロック",
                             on: false) {
                            if blocked.contains(p) {
                                blocked.remove(p)
                            } else {
                                blocked.insert(p)
                            }
                            UserDefaults.standard.set(
                                Array(blocked),
                                forKey: "aurea_open_rooms_blocked")
                            notice = blocked.contains(p)
                                ? "この端末内でブロックしました。"
                                : "ブロックを解除しました。"
                        }
                    }
                }
                Text("メッセージ")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                ForEach(AureaOpenRooms.sampleMessages
                            .filter { !blocked.contains($0.0) },
                        id: \.1) { msg in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(msg.0)
                            .font(.system(size: 12))
                            .foregroundStyle(Aurea.muted)
                        Text(msg.1)
                            .font(.system(size: 15))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(
                                    cornerRadius: 16)
                                    .fill(Aurea.card))
                            .overlay(
                                RoundedRectangle(
                                    cornerRadius: 16)
                                    .strokeBorder(
                                        Aurea.gold,
                                        lineWidth: 1))
                    }
                }
                TextField("メッセージを入力（準備中・送信しません）",
                          text: $composer)
                    .font(.system(size: 16))
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12)
                        .fill(Aurea.navy))
                    .foregroundStyle(.white)
                Button("送信前に確認する") {
                    let masked = AureaFriends.maskPersonal(
                        composer)
                    let gate = AureaOpenRooms.messageGate(
                        joined: joined.contains(room.id),
                        confirmed: true,
                        emergencyStopped: emergencyStopped)
                    notice = (masked.isEmpty
                              ? "（入力なし）" : masked)
                        + "\n" + AureaOpenRooms.gateNotice(gate)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                chip("この部屋を通報", on: false) {
                    notice = "理由: "
                        + AureaOpenRooms.reportReasons
                            .joined(separator: "／")
                        + "。実配線が終わるまで通報は送信しません。"
                }
            } else {
                Text("部屋を選ぶと、メッセージと参加者がここに出ます（準備中）。")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
        }
    }

    private func toggleJoin(_ room: AureaOpenRooms.Room) {
        if joined.contains(room.id) {
            joined.remove(room.id)
            saveJoined()
            notice = "この端末内の参加状態を外しました。実配線は準備中です。"
            return
        }
        let gate = AureaOpenRooms.joinGate(
            room: room, invited: false,
            emergencyStopped: emergencyStopped)
        if gate == .readyPreparing {
            joined.insert(room.id)
            saveJoined()
            notice = "この端末内だけで参加状態にしました。"
                + "実配線が終わるまで実在の部屋には入りません。"
        } else {
            notice = AureaOpenRooms.gateNotice(gate)
        }
    }

    private func saveJoined() {
        UserDefaults.standard.set(
            Array(joined), forKey: "aurea_open_rooms_joined")
    }

    private var createSection: some View {
        section("部屋を作る") {
            TextField("部屋の名前（2〜40文字）", text: $newName)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
            TextField("説明（200文字以内）",
                      text: $newDescription)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
            Text("カテゴリ")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(AureaOpenRooms.categories,
                            id: \.self) { c in
                        chip(c, on: newCategory == c) {
                            newCategory = c
                        }
                    }
                }
            }
            Text("公開／招待制")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            HStack(spacing: 6) {
                ForEach(AureaOpenRooms.Visibility.allCases,
                        id: \.rawValue) { v in
                    chip(v.label, on: newVisibility == v) {
                        newVisibility = v
                    }
                }
            }
            Button("部屋を作る（準備中・端末内下書き）") {
                createRoom()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
        }
    }

    private func createRoom() {
        let name = newName.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let desc = newDescription.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let error = AureaOpenRooms.validateRoom(
            name: name, description: desc,
            category: newCategory)
        let gate = AureaOpenRooms.createGate(
            valid: error == nil,
            emergencyStopped: emergencyStopped)
        guard gate == .readyPreparing else {
            notice = error
                ?? AureaOpenRooms.gateNotice(gate)
            return
        }
        let room = AureaOpenRooms.Room(
            id: "draft_local", name: name, description: desc,
            visibility: newVisibility,
            category: newCategory, sample: false)
        draft = room
        selected = room
        UserDefaults.standard.set(
            AureaOpenRooms.encodeDraft(room),
            forKey: "aurea_open_rooms_draft")
        notice = "「" + name + "」をこの端末内の下書きとして"
            + "保存しました。実配線が終わるまで公開・招待はしません。"
    }

    private var safetySection: some View {
        section("安全") {
            Toggle("メッセージ音（送信音・受信音）",
                   isOn: $messageSounds)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .onChange(of: messageSounds) { _, checked in
                    UserDefaults.standard.set(
                        checked,
                        forKey: AureaMessageSounds.key)
                    if checked {
                        AureaMessageSounds.playReceive()
                    }
                    notice = checked
                        ? "メッセージ音をONにしました（控えめな音量です）。"
                        : "メッセージ音をOFFにしました。"
                }
            Toggle("知らない人からの連絡を制限する（既定でON）",
                   isOn: $strangerLimit)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .onChange(of: strangerLimit) { _, checked in
                    UserDefaults.standard.set(
                        checked,
                        forKey: "aurea_open_rooms_stranger_limit")
                    notice = checked
                        ? "制限をONにしました（既定）。"
                        : "制限をOFFにしました。知らない人からも"
                            + "連絡が来るようになります（準備中）。"
                }
            ForEach(AureaOpenRooms.safety, id: \.0) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.0)
                        .font(.system(size: 16,
                                      weight: .semibold))
                        .foregroundStyle(.white)
                    Text(item.1)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func section(
        _ title: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            content()
        }
        .aureaNeonCard()
    }

    private func chip(
        _ label: String, on: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(on ? Color.black : .white)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Capsule()
                    .fill(on ? Aurea.gold : Aurea.navy))
                .overlay(Capsule().strokeBorder(
                    Aurea.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
