// 友達・メッセージ (preparing) in-app screen.
// Real wiring is not connected: friend count is a
// real 0, the chat preview is labelled サンプル,
// and nothing is sent from here.
//
// 2026-12-25 (AureaChatLineUi): header icons,
// announcement band, long-press face-stamp row +
// menu grid, link preview card and the AI
// suggestion bar under the composer. Preparing
// items say so; copy / partial copy / memo save /
// reply quote / announce pin are on-device only.
import SwiftUI
import Contacts

struct AureaFriendsView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var draft = ""
    @State private var notice: String? = nil
    @State private var announceText =
        AureaChatLineUi.announceSample
    @State private var announceOpen = false
    @State private var quote: String? = nil
    @State private var stamps: [Int: String] = [:]
    @State private var menuTarget: MenuTarget? = nil
    @State private var partialText: String? = nil
    @State private var liveStatus =
        "「友達一覧を読み込む」で実データを取得します（ログインが必要です）。"
    @State private var liveLines: [String] = []
    @State private var incomingReqs:
        [(id: String, line: String)] = []
    @State private var sendHandle = ""
    @State private var sendBody = ""
    @State private var confirmSend = false
    // Invite card (2026-12-28): contacts are real
    // device data after permission; share only via
    // the OS sheet after confirmation.
    @State private var contactNames: [String]? = nil
    @State private var contactSearch = ""
    @State private var sharePerson: String? = nil
    @State private var confirmShare = false
    @State private var showShareSheet = false

    struct MenuTarget: Identifiable {
        let index: Int
        let text: String
        var id: Int { index }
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
                        Text(AureaFriends.title)
                            .font(.system(size: 22,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    Text(AureaFriends.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)

                    liveSection

                    section("友達追加") {
                        ForEach(AureaFriends.AddMethod.allCases,
                                id: \.rawValue) { m in
                            row(m.label, m.body) {
                                notice = m.body
                                    + "。実配線が終わるまで追加はできません。"
                                    + "知らない人からの連絡は既定で制限します。"
                            }
                        }
                    }

                    inviteSection

                    section("友達") {
                        Text("まだ友達はいません（0人）。"
                             + "QR・ID・招待リンクで追加できるようになります（準備中）。")
                            .font(.system(size: 14))
                            .foregroundStyle(Aurea.muted)
                    }

                    messageSection

                    section("AIが間に入る") {
                        ForEach(AureaFriends.aiAssist,
                                id: \.0) { item in
                            row(item.0, item.1) {
                                notice = item.1
                                    + "。送信は本人の確認後で、"
                                    + "緊急停止中は実行しません。"
                            }
                        }
                    }

                    section("安全") {
                        ForEach(AureaFriends.safety,
                                id: \.0) { item in
                            row(item.0, item.1) {
                                notice = item.1
                            }
                        }
                    }

                    section("できること（準備中）") {
                        ForEach(AureaFriends.plus,
                                id: \.id) { p in
                            row(p.title, p.body) {
                                if p.id == "agent_coord" {
                                    // 実配線済みの共同共有
                                    // (agent-network) への案内。
                                    notice = p.body
                                        + " 共同共有（相手の"
                                        + "AUREAとつながる）から"
                                        + "招待コードで実接続"
                                        + "できます。提案は同意"
                                        + "して送った時だけ相手へ"
                                        + "届き、相手の承認で"
                                        + "決まります。"
                                } else {
                                    notice = p.body
                                        + " 送信・支払い・削除は"
                                        + "承認必須で、緊急停止中"
                                        + "は実行しません。"
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaFriends.title)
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
            .confirmationDialog(
                "送信の確認", isPresented: $confirmSend) {
                Button("送る") {
                    Task { await sendLive() }
                }
                Button("やめる", role: .cancel) {}
            } message: {
                Text("@" + sendHandle + " へ送ります。")
            }
            .sheet(item: $menuTarget) { target in
                AureaFriendsLongPressSheet(
                    text: target.text,
                    currentStamp: stamps[target.index],
                    onStamp: { stamp in
                        stamps[target.index] =
                            AureaChatLineUi.toggleStamp(
                                current: stamps[target.index],
                                tapped: stamp)
                        menuTarget = nil
                    },
                    onItem: { item in
                        menuTarget = nil
                        handleMenuItem(item,
                                       text: target.text)
                    })
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: Binding(
                get: { partialText != nil },
                set: { if !$0 { partialText = nil } })) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("部分コピー")
                        .font(.headline)
                    Text("長押しで部分を選んでコピーできます。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(partialText ?? "")
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity,
                               alignment: .leading)
                    Button("閉じる") { partialText = nil }
                        .frame(maxWidth: .infinity,
                               minHeight: 44)
                }
                .padding(20)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .interactiveDismissDisabled(false)
            }
        }
    }

    // MARK: - Live dive-social (2026-12-28)

    private var liveSection: some View {
        section("友達一覧・メッセージ送信") {
            Text("ログイン中のみ使えます。友達一覧は実データだけを表示し、"
                 + "メッセージは友達にだけ送れます。"
                 + "届いた申請・新しいメッセージはアプリ通知で知らせます"
                 + "（通知一覧の通知設定でON/OFFできます）。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Text(emergencyStopped
                 ? "緊急停止中です。送信しません。"
                 : liveStatus)
                .font(.system(size: 14))
                .foregroundStyle(Aurea.gold)
            Button("友達一覧を読み込む") {
                Task { await loadLive() }
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            ForEach(liveLines, id: \.self) { line in
                Text(line)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ForEach(incomingReqs, id: \.id) { req in
                HStack(spacing: 8) {
                    Text(req.line)
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                    Spacer()
                    Button("友達になる") {
                        Task {
                            await decide(req.id, accept: true)
                        }
                    }
                    .frame(minHeight: 48)
                    Button("断る") {
                        Task {
                            await decide(req.id, accept: false)
                        }
                    }
                    .frame(minHeight: 48)
                }
            }
            TextField("相手のユーザーID（例: vert）",
                      text: $sendHandle)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            TextField("メッセージ（1000文字まで）",
                      text: $sendBody)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
            Button("メッセージを送る") {
                if emergencyStopped {
                    liveStatus = "緊急停止中です。送信しません。"
                } else if sendHandle.isEmpty
                    || sendBody.isEmpty
                    || sendBody.count > 1000 {
                    liveStatus = "相手のユーザーIDとメッセージ"
                        + "（1〜1000文字）を入力してください。"
                } else {
                    confirmSend = true
                }
            }
            .frame(maxWidth: .infinity, minHeight: 48)
        }
    }

    private func socialError(_ reply: [String: Any]) -> String? {
        switch reply["error"] as? String {
        case nil: return nil
        case "not_signed_in":
            return "ログインが必要です。サインインしてから開き直してください。"
        case "dive_social_preparing":
            return "実配線は準備中です。"
        case "not_friends":
            return "友達ではない相手へは送れません。"
        case "blocked":
            return "ブロック関係のため送れません。"
        case "profile_required":
            return "先にユーザーID・検索で自分のIDを決めてください。"
        case "secret_not_allowed":
            return "秘密情報らしい内容は送れません。"
        default:
            return "できませんでした。時間をおいて試してください。"
        }
    }

    private func personLine(_ item: [String: Any]) -> String {
        let handle = item["handle"] as? String ?? ""
        let name = item["display_name"] as? String ?? ""
        if !name.isEmpty && !handle.isEmpty {
            return name + "（@" + handle + "）"
        }
        if !handle.isEmpty { return "@" + handle }
        return name.isEmpty ? "（名前未設定）" : name
    }

    private func loadLive() async {
        liveStatus = "読み込んでいます…"
        let reply = await AureaServerClient().diveSocial(
            ["action": "friends_mine"])
        if let error = socialError(reply) {
            liveStatus = error
            return
        }
        var lines: [String] = []
        var reqs: [(id: String, line: String)] = []
        var total = 0
        for (key, label) in [("friends", "友達"),
                             ("incoming", "届いた申請"),
                             ("outgoing", "申請中")] {
            let rows = reply[key] as? [[String: Any]] ?? []
            if rows.isEmpty { continue }
            total += rows.count
            lines.append(label + " " + String(rows.count) + "件")
            for row in rows {
                if key == "incoming",
                   let rid = row["request_id"] as? String,
                   !rid.isEmpty {
                    reqs.append((rid, personLine(row)))
                } else {
                    lines.append(personLine(row))
                }
            }
        }
        liveLines = lines
        incomingReqs = reqs
        liveStatus = total == 0
            ? "友達はまだ0人です。申請もありません。"
                + "ユーザーID・検索から友達追加を申請できます。"
            : "実データを表示しています（合計"
                + String(total) + "件）。"
        // 新着チェック: 申請数・受信総数の増加で汎用通知。
        let incoming = (reply["incoming"]
            as? [[String: Any]])?.count ?? 0
        if AureaDiveNotify.grew(
            seen: AureaDiveNotify.seenCount("friend_req"),
            now: incoming) {
            FinishNotifier.shared.postFriendRequest()
        }
        AureaDiveNotify.setSeenCount("friend_req", incoming)
        let friends = Array(
            (reply["friends"] as? [[String: Any]] ?? [])
                .prefix(20))
        if !friends.isEmpty {
            var received = 0
            var counted = true
            for f in friends {
                guard let h = f["handle"] as? String
                else { continue }
                let mr = await AureaServerClient().diveSocial(
                    ["action": "messages_list", "handle": h])
                guard let msgs = mr["messages"]
                    as? [[String: Any]] else {
                    counted = false
                    break
                }
                received += msgs.filter {
                    ($0["mine"] as? Bool) == false
                }.count
            }
            if counted {
                if AureaDiveNotify.grew(
                    seen: AureaDiveNotify.seenCount("message"),
                    now: received) {
                    FinishNotifier.shared
                        .postMessageReceived()
                }
                AureaDiveNotify.setSeenCount(
                    "message", received)
            }
        }
    }

    private func decide(_ requestId: String,
                        accept: Bool) async {
        if emergencyStopped {
            liveStatus = "緊急停止中です。決めません。"
            return
        }
        let reply = await AureaServerClient().diveSocial(
            ["action": "friend_decide",
             "request_id": requestId, "accept": accept])
        liveStatus = socialError(reply) ?? (accept
            ? "友達になりました。一覧を読み込み直してください。"
            : "申請を断りました。一覧を読み込み直してください。")
    }

    private func sendLive() async {
        if emergencyStopped {
            liveStatus = "緊急停止中です。送信しません。"
            return
        }
        let handle = sendHandle
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "@", with: "")
            .lowercased()
        let reply = await AureaServerClient().diveSocial(
            ["action": "message_send",
             "handle": handle, "body": sendBody])
        if let error = socialError(reply) {
            liveStatus = error
        } else {
            sendBody = ""
            liveStatus = "@" + handle + " へ送信しました。"
        }
    }

    // MARK: - Message sample with LINE-style elements

    private var messageSection: some View {
        section("メッセージ") {
            // Header icons: 検索 / 通話 / カレンダー /
            // メニュー (all 準備中 here).
            HStack(spacing: 8) {
                Spacer()
                ForEach(AureaChatLineUi.headerActions) {
                    action in
                    Button {
                        notice = action.noteJa
                    } label: {
                        Text(action.glyph)
                            .font(.system(size: 17))
                            .frame(width: 44, height: 44)
                            .background(Circle()
                                .fill(Aurea.card))
                            .overlay(Circle().strokeBorder(
                                Aurea.gold, lineWidth: 1))
                    }
                    .accessibilityLabel(
                        action.label(lang: "ja")
                        + "（準備中）")
                }
            }
            Text(AureaFriends.sampleLabel)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Aurea.gold)

            // Announcement band: megaphone + pinned
            // text, one line closed / full text open.
            HStack(spacing: 8) {
                Text("📣")
                    .accessibilityLabel(
                        AureaChatLineUi.announceLabel)
                Text(announceText)
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                    .lineLimit(AureaChatLineUi
                        .announceLineLimit(
                            open: announceOpen))
                    .frame(maxWidth: .infinity,
                           alignment: .leading)
                Button(announceOpen
                       ? AureaChatLineUi.announceClose
                       : AureaChatLineUi.announceOpen) {
                    announceOpen.toggle()
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Aurea.gold)
                .frame(minWidth: 48, minHeight: 44)
            }
            .padding(.horizontal, 10)
            .background(RoundedRectangle(cornerRadius: 14)
                .fill(Aurea.card))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Aurea.violet, lineWidth: 1))

            ForEach(Array(AureaFriends.sampleChat
                .enumerated()), id: \.offset) { index, msg in
                VStack(alignment: msg.mine
                       ? .trailing : .leading, spacing: 3) {
                    HStack(alignment: .bottom, spacing: 4) {
                        if msg.mine { Spacer() }
                        Text(msg.text)
                            .font(.system(size: 15))
                            .foregroundStyle(msg.mine
                                ? Color.black : Color.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(
                                cornerRadius: 16)
                                .fill(msg.mine
                                    ? Color(red: 0.48,
                                            green: 0.90,
                                            blue: 0.58)
                                    : Aurea.card))
                            .overlay(RoundedRectangle(
                                cornerRadius: 16)
                                .strokeBorder(msg.mine
                                    ? Color.clear
                                    : Aurea.gold.opacity(0.6),
                                    lineWidth: 1))
                            .onLongPressGesture {
                                menuTarget = MenuTarget(
                                    index: index,
                                    text: msg.text)
                            }
                            .accessibilityHint(
                                "長押しでスタンプとメニュー")
                        if msg.mine {
                            Text("既読")
                                .font(.system(size: 11))
                                .foregroundStyle(Aurea.muted)
                        } else { Spacer() }
                    }
                    if let stamp = stamps[index] {
                        Text(stamp).font(.system(size: 15))
                    }
                    // Link preview card: host only,
                    // never fetched.
                    if let preview = AureaChatLineUi
                        .linkPreview(msg.text) {
                        Button {
                            notice = preview.url + "\n"
                                + AureaChatLineUi
                                    .linkPreviewNote
                                + "。サンプルのため開きません。"
                        } label: {
                            VStack(alignment: .leading,
                                   spacing: 2) {
                                Text("🔗 " + preview.host)
                                    .font(.system(
                                        size: 15,
                                        weight: .bold))
                                    .foregroundStyle(Aurea.gold)
                                Text(preview.url)
                                    .font(.system(size: 13))
                                    .foregroundStyle(Aurea.muted)
                                Text(AureaChatLineUi
                                    .linkPreviewNote)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Aurea.muted)
                            }
                            .frame(maxWidth: .infinity,
                                   alignment: .leading)
                            .padding(12)
                            .background(RoundedRectangle(
                                cornerRadius: 14)
                                .fill(Aurea.navy))
                            .overlay(RoundedRectangle(
                                cornerRadius: 14)
                                .strokeBorder(Aurea.violet,
                                              lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            "リンク " + preview.host
                            + "（サンプル）")
                    }
                }
            }

            if let quote {
                HStack(spacing: 8) {
                    Text("引用: " + quote)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity,
                               alignment: .leading)
                    Button {
                        self.quote = nil
                    } label: {
                        Text("✕")
                            .foregroundStyle(Aurea.gold)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("引用をやめる")
                }
                .padding(.horizontal, 10)
                .background(RoundedRectangle(
                    cornerRadius: 12).fill(Aurea.navy))
                .overlay(RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Aurea.line, lineWidth: 1))
            }

            TextField("メッセージを入力（準備中・送信しません）",
                      text: $draft)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 16))

            // AI suggestion bar under the composer:
            // fills a draft only, never sends.
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(AureaChatLineUi.aiSuggestions) {
                        suggestion in
                        Button("✦ "
                               + suggestion.label(lang: "ja")) {
                            draft = suggestion.draftJa
                        }
                        .font(.system(size: 13,
                                      weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 48)
                        .background(Capsule()
                            .fill(Aurea.navy))
                        .overlay(Capsule().strokeBorder(
                            Aurea.violet, lineWidth: 1))
                    }
                }
            }

            Button("送信前に確認する") {
                let masked =
                    AureaFriends.maskPersonal(draft)
                let gate = AureaFriends.sendGate(
                    isFriend: false, confirmed: true,
                    emergencyStopped: emergencyStopped)
                notice = (masked.isEmpty
                    ? "（入力なし）" : masked)
                    + "\n"
                    + AureaFriends.gateNotice(gate)
            }
            .foregroundStyle(Aurea.gold)
            .frame(minHeight: 44)
        }
    }

    private func handleMenuItem(
        _ item: AureaChatLineUi.MenuItem, text: String
    ) {
        switch item.id {
        case "copy":
            UIPasteboard.general.string = text
            notice = "クリップボードにコピーしました。"
        case "partial":
            partialText = text
        case "memo":
            let defaults = UserDefaults.standard
            let memos = AureaChatLineUi.addMemo(
                AureaChatLineUi.decodeMemos(
                    defaults.string(
                        forKey: "aurea_friends_memos")),
                AureaFriends.maskPersonal(text))
            defaults.set(
                AureaChatLineUi.encodeMemos(memos),
                forKey: "aurea_friends_memos")
            notice = "この端末のメモに保存しました（"
                + String(memos.count)
                + "件）。外部には送りません。"
        case "reply":
            quote = text
        case "announce":
            announceText = text
            announceOpen = true
            notice = "上部のアナウンス帯に固定しました"
                + "（この画面・端末内のみ）。"
        default:
            notice = item.noteJa
        }
    }


    // 招待カード (2026-12-28, structure reference
    // only): big heading, short description, one
    // large coloured share button, small note +
    // blue link, contacts list + search + invite.
    private var inviteSection: some View {
        section("友達を招待する") {
            Text("リンクをシェアして、一緒に使ってもらえます。")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            Button {
                sharePerson = nil
                confirmShare = true
            } label: {
                Text("リンクをシェア")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.black)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(LinearGradient(
                        colors: [Color(red: 245 / 255,
                                       green: 196 / 255,
                                       blue: 81 / 255),
                                 Color(red: 1, green: 215 / 255,
                                       blue: 0)],
                        startPoint: .leading,
                        endPoint: .trailing),
                        in: RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("invite-share")
            HStack(alignment: .top, spacing: 8) {
                Text("スマホAIは準備中です。配布はまだ始まっていません。")
                    .font(.system(size: 12))
                    .foregroundStyle(Aurea.muted)
                Spacer(minLength: 0)
                Button("詳しくはこちら") {
                    notice = "リンクをシェアすると、相手に"
                        + "案内ページ（準備中）が届きます。"
                        + "送信は共有シートであなたが選んだ"
                        + "アプリからだけ行われ、自動送信は"
                        + "しません。緊急停止中はシェア"
                        + "できません。"
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color(red: 110 / 255,
                                       green: 168 / 255,
                                       blue: 1))
                .frame(minHeight: 44)
            }
            Text("連絡先から招待")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .padding(.top, 8)
            if let names = contactNames {
                Text("連絡先 \(names.count)件（この端末の実データ）")
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.muted)
                TextField("連絡先を検索", text: $contactSearch)
                    .font(.system(size: 16))
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "invite-contact-search")
                let shown = names.filter {
                    contactSearch.isEmpty
                        || $0.localizedCaseInsensitiveContains(
                            contactSearch)
                }.prefix(50)
                if shown.isEmpty {
                    Text("表示できる連絡先がありません。")
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                }
                ForEach(Array(shown), id: \.self) { name in
                    HStack(spacing: 10) {
                        Text(name)
                            .font(.system(size: 16))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Button("招待") {
                            sharePerson = name
                            confirmShare = true
                        }
                        .font(.system(size: 14,
                                      weight: .bold))
                        .foregroundStyle(Color.black)
                        .frame(minWidth: 76, minHeight: 44)
                        .background(Color(red: 245 / 255,
                                          green: 196 / 255,
                                          blue: 81 / 255),
                                    in: Capsule())
                    }
                }
            } else {
                Text("連絡先はまだ表示していません。"
                     + "許可すると、この端末の連絡先一覧から"
                     + "招待できる人を選べます。")
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.muted)
                Button("連絡先を表示する") {
                    loadContacts()
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier(
                    "invite-contacts-load")
            }
        }
        .confirmationDialog(
            "シェアの確認", isPresented: $confirmShare) {
            Button("シェアする") {
                if emergencyStopped {
                    notice = "緊急停止中は招待リンクを"
                        + "シェアしません。"
                } else {
                    showShareSheet = true
                }
            }
            Button("やめる", role: .cancel) {}
        } message: {
            Text((sharePerson.map {
                    $0 + " さんへの招待リンク"
                 } ?? "招待リンク")
                 + "を共有シートで送ります。")
        }
        .sheet(isPresented: $showShareSheet) {
            AureaInviteShareSheet(
                text: "AUREA Dive（スマホAI、準備中）"
                    + "の案内です: "
                    + "https://aureaswap.com"
                    + "/ai-phone-agent?lang=ja")
        }
    }

    private func loadContacts() {
        let store = CNContactStore()
        store.requestAccess(for: .contacts) { granted, _ in
            guard granted else {
                DispatchQueue.main.async {
                    notice = "連絡先の許可がありません。"
                        + "設定アプリから許可してください。"
                }
                return
            }
            var names: [String] = []
            let request = CNContactFetchRequest(
                keysToFetch: [
                    CNContactGivenNameKey as CNKeyDescriptor,
                    CNContactFamilyNameKey as CNKeyDescriptor,
                ])
            try? store.enumerateContacts(
                with: request) { contact, stop in
                let name = [contact.familyName,
                            contact.givenName]
                    .filter { !$0.isEmpty }
                    .joined(separator: " ")
                if !name.isEmpty { names.append(name) }
                if names.count >= 500 {
                    stop.pointee = true
                }
            }
            DispatchQueue.main.async {
                contactNames = Array(Set(names)).sorted()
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
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.line, lineWidth: 1))
    }

    private func row(
        _ title: String, _ body: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(title)
                        .font(.system(size: 16,
                                      weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(AureaFriends.preparing)
                        .font(.system(size: 11,
                                      weight: .bold))
                        .foregroundStyle(Aurea.gold)
                }
                Text(body)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }
}

/// Long-press sheet: face-stamp row (5 + ＋) over a
/// 4-column menu grid. Preparing items are dimmed
/// and labelled 準備中; tapping one only explains it.
struct AureaFriendsLongPressSheet: View {
    let text: String
    let currentStamp: String?
    let onStamp: (String) -> Void
    let onItem: (AureaChatLineUi.MenuItem) -> Void
    @State private var showMore = false

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 4) {
                    ForEach(AureaChatLineUi.faceStamps,
                            id: \.self) { stamp in
                        stampButton(stamp)
                    }
                    Button {
                        showMore.toggle()
                    } label: {
                        Text("＋")
                            .font(.system(size: 22))
                            .foregroundStyle(Aurea.muted)
                            .frame(maxWidth: .infinity,
                                   minHeight: 48)
                    }
                    .accessibilityLabel("その他のスタンプ")
                }
                if showMore {
                    HStack(spacing: 4) {
                        ForEach(AureaChatLineUi.moreStamps,
                                id: \.self) { stamp in
                            stampButton(stamp)
                        }
                    }
                }
                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(.flexible()),
                        count: 4),
                    spacing: 8) {
                    ForEach(AureaChatLineUi.menuGrid) { item in
                        Button {
                            onItem(item)
                        } label: {
                            VStack(spacing: 4) {
                                Text(item.glyph)
                                    .font(.system(size: 20))
                                Text(item.label(lang: "ja"))
                                    .font(.system(size: 11))
                                    .multilineTextAlignment(
                                        .center)
                                if item.preparing {
                                    Text(AureaFriends.preparing)
                                        .font(.system(size: 10))
                                        .foregroundStyle(
                                            Aurea.muted)
                                }
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity,
                                   minHeight: 64)
                            .opacity(item.preparing ? 0.55 : 1)
                        }
                        .accessibilityLabel(
                            item.label(lang: "ja")
                            + (item.preparing
                               ? "（準備中）" : ""))
                    }
                }
            }
            .padding(16)
        }
        .background(Aurea.navy.ignoresSafeArea())
    }

    private func stampButton(_ stamp: String) -> some View {
        Button {
            onStamp(stamp)
        } label: {
            Text(stamp)
                .font(.system(size: 24))
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(stamp == currentStamp
                          ? Aurea.card : Color.clear))
                .overlay(RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(stamp == currentStamp
                                  ? Aurea.gold : Color.clear,
                                  lineWidth: 1))
        }
        .accessibilityLabel(stamp)
    }
}


/// OS share sheet for the invite link (user picks
/// the app; nothing sends automatically).
struct AureaInviteShareSheet: UIViewControllerRepresentable {
    var text: String
    func makeUIViewController(
        context: Context) -> UIActivityViewController {
        UIActivityViewController(
            activityItems: [text], applicationActivities: nil)
    }
    func updateUIViewController(
        _ controller: UIActivityViewController,
        context: Context) {}
}
