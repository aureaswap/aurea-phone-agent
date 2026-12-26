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

    struct MenuTarget: Identifiable {
        let index: Int
        let text: String
        var id: Int { index }
    }

    var body: some View {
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
                        Text(AureaFriends.preparing)
                            .font(.system(size: 12,
                                          weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Capsule()
                                .fill(Aurea.gold))
                    }
                    Text(AureaFriends.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)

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
            }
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
