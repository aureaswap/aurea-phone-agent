// AUREA Dive chat-centered home (added 2026-12-20, Apache-2.0 fork
// modification). Layout: top bar (menu / official Vert logo + AUREA +
// current work state / voice call + affiliate gift), chat transcript,
// rounded composer (+ / mic / send) and a five-item bottom nav.
// Approval requests rise as a bottom sheet card; the safety gate,
// billing and emergency stop are unchanged (AureaSafety / engine).
#if !LAB_PAD
import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct AureaChatHomeView: View {
    @ObservedObject var session: PilotSession
    @ObservedObject var engine: AureaAgentEngine
    @ObservedObject private var safety = AureaSafety.shared
    @ObservedObject private var prefs = AureaPhonePreferences.shared

    /// Current work state shown under the AUREA wordmark.
    let phaseText: String
    let heard: String
    let reply: String
    var talk: () -> Void
    var primary: () -> Void          // prepare-and-wait / stop
    var openSetup: () -> Void
    var openDetails: () -> Void
    var openSettings: () -> Void     // approval, login, log (AureaAgentView)

    @State private var draft = ""
    // Build 24: the transcript renders prefs.history live (already
    // secret-redacted, capped at 30), so clearing history in
    // settings clears the screen too and a raw secret in a goal is
    // never shown back on screen.
    @State private var conversationTurns = 0
    @State private var wasSharing = false
    @State private var shareNotice = ""
    @State private var shareNeedsReconsent = false

    @State private var showMenu = false
    @State private var showGift = false
    @State private var showPhotoPicker = false
    @State private var showFilePicker = false
    @State private var pickedPhoto: PhotosPickerItem?
    @State private var attachedImage: Image?
    @FocusState private var composerFocused: Bool

    private var active: Bool { session.phase != .idle && session.phase != .ready }
    private var workState: String {
        if safety.emergencyStopped { return "緊急停止中" }
        if engine.running { return engine.status }
        return phaseText
    }
    // Build 29: typed text always sends (busy reply while
    // running); the stop button only shows with an empty draft.
    private var composerAction: AureaChatReply.ComposerAction {
        AureaChatReply.composerAction(running: engine.running,
                                      draft: draft)
    }
    private var canSend: Bool { composerAction == .send }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Divider().overlay(Theme.hairline)
            transcript
            emergencyRow
            composer
            bottomNav
        }
        .background(Theme.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showMenu) { menuSheet }
        .sheet(isPresented: $showGift) { giftSheet }
        .photosPicker(isPresented: $showPhotoPicker, selection: $pickedPhoto,
                      matching: .images)
        .fileImporter(isPresented: $showFilePicker,
                      allowedContentTypes: [.item],
                      allowsMultipleSelection: true) { result in
            handlePickedFile(result)
        }
        .onChange(of: pickedPhoto) { _, item in
            guard let item else { return }
            Task {
                let data = try? await item.loadTransferable(type: Data.self)
                if let data, data.count > AureaChatReply.maxAttachmentBytes {
                    prefs.appendHistory(fromUser: true, text: "📷 画像を送信しました")
                    engine.attachmentNotice(
                        AureaChatReply.attachmentTooLargeReply(name: "画像"))
                } else if let data, let ui = UIImage(data: data) {
                    attachedImage = Image(uiImage: ui)
                    prefs.appendHistory(fromUser: true, text: "📷 画像を送信しました")
                    engine.attachment(name: "画像", isImage: true, textPreview: nil)
                } else {
                    engine.attachmentNotice(
                        "画像を受け取れませんでした。もう一度選んでください。")
                }
                pickedPhoto = nil
            }
        }
        .onChange(of: engine.running) { _, running in
            // Continuous conversation (build 23, default OFF): after a
            // finished run, listen again unless stopped / capped.
            guard !running else { return }
            let relisten = AureaConversationLoop.shouldRelisten(
                enabled: prefs.conversationMode,
                finishedReason: engine.status,
                emergencyStop: safety.emergencyStopped,
                runActive: engine.running || engine.pendingApproval != nil,
                turnsSoFar: conversationTurns)
            if relisten {
                conversationTurns += 1
                Task {
                    try? await Task.sleep(for: .milliseconds(
                        AureaConversationLoop.relistenDelayMs))
                    if prefs.conversationMode && !safety.emergencyStopped
                        && !engine.running {
                        talk()
                    }
                }
            } else if prefs.conversationMode
                && conversationTurns >= AureaConversationLoop.maxTurns {
                // Stay capped until a manual instruction (build 24:
                // resetting here restarted listening forever).
                shareNotice = AureaConversationLoop.turnCapMessage()
            }
        }
        .onReceive(session.screen.$isSharing) { sharing in
            // Share lost mid-run without the user stopping it:
            // consent is single-use, so ask to grant again.
            // userStopped = preparation itself was stopped by the
            // user (phase back to idle/ready). Build 24: this used
            // !engine.running, which hid the notice whenever a run
            // was not active and showed it for a manual stop mid-run.
            if AureaScreenShareRecovery.needsReconsentNotice(
                wasActive: wasSharing, isActive: sharing,
                userStopped: !active && !engine.running,
                emergencyStop: safety.emergencyStopped) {
                shareNotice = AureaScreenShareRecovery.noticeMessage()
                shareNeedsReconsent = true
            }
            if sharing { shareNeedsReconsent = false }
            wasSharing = sharing
        }
        .sheet(item: $engine.pendingApproval) { pending in
            approvalSheet(pending)
                .presentationDetents([.height(380)])
                .presentationDragIndicator(.visible)
                // A swipe must never decide: only 許可 / 許可しない resolves
                // the gate, exactly like the previous alert.
                .interactiveDismissDisabled(true)
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 10) {
            Button { showMenu = true } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.title3.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(Theme.surface, in: Circle())
                    .overlay(Circle().strokeBorder(Theme.hairline, lineWidth: 0.5))
            }
            .accessibilityIdentifier("chat-menu")
            .accessibilityLabel("メニュー")

            Spacer(minLength: 0)

            HStack(spacing: 10) {
                Image("VertFace")
                    .resizable().scaledToFill()
                    .frame(width: 46, height: 46)
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(
                        LinearGradient(colors: [Aurea.gold, Aurea.violet],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 2))
                    .shadow(color: Aurea.violet.opacity(0.45), radius: 8)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text("AUREA")
                            .font(.system(.title3, design: .rounded, weight: .heavy))
                            .foregroundStyle(LinearGradient(
                                colors: [Aurea.gold, Aurea.violetSoft],
                                startPoint: .leading, endPoint: .trailing))
                        Text("準備中")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Aurea.warn.opacity(0.18), in: Capsule())
                            .foregroundStyle(Aurea.warn)
                    }
                    HStack(spacing: 5) {
                        Circle()
                            .fill(safety.emergencyStopped ? Theme.stop
                                  : engine.running || active ? Theme.listen : Theme.socket)
                            .frame(width: 7, height: 7)
                        Text(workState)
                            .font(.caption).foregroundStyle(Theme.ink2)
                            .lineLimit(1)
                    }
                    .accessibilityIdentifier("work-state")
                }
            }

            Spacer(minLength: 0)

            Button(action: talk) {
                Image(systemName: "phone.fill")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(Theme.surface, in: Circle())
                    .overlay(Circle().strokeBorder(Theme.hairline, lineWidth: 0.5))
            }
            .accessibilityIdentifier("voice-call")
            .accessibilityLabel("音声で話す")

            Button { showGift = true } label: {
                Image(systemName: "gift.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Aurea.gold)
                    .frame(width: 44, height: 44)
                    .background(Theme.surface, in: Circle())
                    .overlay(Circle().strokeBorder(Aurea.gold.opacity(0.55), lineWidth: 1))
            }
            .accessibilityIdentifier("affiliate-gift")
            .accessibilityLabel("アフィリエイトコードのプレゼント")
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 14).padding(.vertical, 8)
    }

    // MARK: - Transcript

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    welcomeCard
                    ForEach(Array(prefs.history.enumerated()), id: \.offset) { _, entry in
                        bubble(entry.text, mine: entry.fromUser)
                    }
                    if !shareNotice.isEmpty {
                        bubble(shareNotice, mine: false)
                        if shareNeedsReconsent && !session.prepared && !active {
                            Button("準備して待機する（画面共有を許可し直す）",
                                   action: primary)
                                .buttonStyle(InstrumentKey(fill: Theme.hero))
                                .font(.subheadline.bold())
                                .accessibilityIdentifier("share-reconsent")
                        }
                    }
                    if let attachedImage {
                        HStack {
                            Spacer(minLength: 48)
                            attachedImage.resizable().scaledToFit()
                                .frame(maxWidth: 220, maxHeight: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    if !heard.isEmpty { bubble(heard, mine: true) }
                    if !reply.isEmpty { bubble(reply, mine: false) }
                    ForEach(Array(engine.log.enumerated()), id: \.offset) { _, line in
                        bubble(line, mine: false)
                    }
                    if engine.running {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(engine.status).font(.footnote).foregroundStyle(Theme.ink2)
                        }
                        .padding(.leading, 4)
                    }
                    Color.clear.frame(height: 1).id("chat-bottom")
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: engine.log.count) {
                withAnimation { proxy.scrollTo("chat-bottom", anchor: .bottom) }
            }
            .onChange(of: prefs.history.count) {
                withAnimation { proxy.scrollTo("chat-bottom", anchor: .bottom) }
            }
        }
    }

    private var welcomeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("何をしましょうか？")
                .font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
            Text(session.prepared
                 ? "下の入力欄に指示を書くか、電話ボタンで音声で話してください。送信・購入・削除・署名の前には必ず承認カードが出ます。"
                 : "まず「準備して待機する」を押してください（基板接続＋画面共有）。そのあと、下の入力欄や音声で指示できます。")
                .font(.subheadline).foregroundStyle(Theme.ink2)
            if !session.prepared && !active {
                Button("準備して待機する", action: primary)
                    .buttonStyle(InstrumentKey(fill: Theme.hero))
                    .font(.subheadline.bold())
                    .accessibilityIdentifier("primary-action")
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(["メモを開いてテストと入力して",
                             "設定を開いてバッテリーを見せて",
                             "Safariを開いて"], id: \.self) { example in
                        Button(example) { draft = example; composerFocused = true }
                            .font(.footnote.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Theme.key, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.hairline, lineWidth: 0.5))
                            .foregroundStyle(Theme.ink)
                    }
                }
            }
            Text("開始時に0.01クレジット（ログイン時のみ）。画面の文字だけをサーバーへ送り、スクリーンショットは送りません。")
                .font(.caption).foregroundStyle(Theme.ink2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Aurea.radius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Aurea.radius, style: .continuous)
            .strokeBorder(LinearGradient(colors: [Aurea.gold.opacity(0.7), Aurea.violet.opacity(0.7)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing),
                          lineWidth: 1))
    }

    private func bubble(_ text: String, mine: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            if mine { Spacer(minLength: 48) }
            if !mine {
                Image("VertFace").resizable().scaledToFill()
                    .frame(width: 28, height: 28).clipShape(Circle())
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(.subheadline)
                .foregroundStyle(mine ? Color.black : Theme.ink)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(mine ? AnyShapeStyle(LinearGradient(
                                colors: [Aurea.gold, Aurea.violetSoft],
                                startPoint: .topLeading, endPoint: .bottomTrailing))
                                 : AnyShapeStyle(Theme.surface),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(mine ? Color.clear : Theme.hairline, lineWidth: 0.5))
            if !mine { Spacer(minLength: 48) }
        }
        .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
    }

    // MARK: - Emergency stop (always on screen, unchanged safety spec)

    private var emergencyRow: some View {
        HStack {
            if safety.anyApprovalOff {
                Label("承認OFFのカテゴリがあります", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption.weight(.semibold)).foregroundStyle(Aurea.warn)
            }
            Spacer()
            if safety.emergencyStopped {
                Button("緊急停止を解除する") { safety.clearEmergencyStop() }
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Theme.signal, in: Capsule())
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("emergency-stop-clear")
            } else {
                Button {
                    engine.emergencyStop()
                    if active { primary() }
                } label: {
                    Label("緊急停止", systemImage: "octagon.fill")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Theme.stop.opacity(0.14), in: Capsule())
                        .overlay(Capsule().strokeBorder(Theme.stop, lineWidth: 1))
                        .foregroundStyle(Theme.stop)
                }
                .accessibilityIdentifier("emergency-stop")
            }
        }
        .padding(.horizontal, 16).padding(.top, 6)
    }

    // MARK: - Composer

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 6) {
            Menu {
                Button("写真を送る", systemImage: "photo") { showPhotoPicker = true }
                Button("ファイルを送る", systemImage: "doc") { showFilePicker = true }
                Button("セットアップ", systemImage: "wrench.and.screwdriver", action: openSetup)
                Button("詳細・履歴", systemImage: "clock.arrow.circlepath", action: openDetails)
                Button("承認と安全・ログイン", systemImage: "shield.lefthalf.filled", action: openSettings)
                Button("アフィリエイトコードのプレゼント", systemImage: "gift.fill") { showGift = true }
            } label: {
                Image(systemName: "plus")
                    .font(.body.weight(.bold))
                    .frame(width: 38, height: 38)
                    .background(Theme.key, in: Circle())
                    .foregroundStyle(Theme.ink)
            }
            .accessibilityIdentifier("composer-plus")
            .accessibilityLabel("その他")

            TextField("AUREAに指示する", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .focused($composerFocused)
                .padding(.vertical, 9)
                .accessibilityIdentifier("chat-input")

            Button(action: talk) {
                Image(systemName: "mic.fill")
                    .font(.body.weight(.semibold))
                    .frame(width: 38, height: 38)
                    .foregroundStyle(Theme.ink2)
            }
            .accessibilityIdentifier("composer-mic")
            .accessibilityLabel("音声で指示する")

            Button(action: send) {
                Image(systemName: composerAction == .stop
                      ? "stop.fill" : "arrow.up")
                    .font(.body.weight(.heavy))
                    .frame(width: 38, height: 38)
                    .background(composerAction == .stop ? Theme.stop
                                : canSend ? Aurea.gold : Theme.key, in: Circle())
                    .foregroundStyle(composerAction == .stop ? .white
                                     : canSend ? .black : Theme.ink2)
            }
            .disabled(composerAction == .disabled)
            .accessibilityIdentifier("chat-send")
            .accessibilityLabel(composerAction == .stop ? "停止" : "送信")
        }
        .padding(.horizontal, 8).padding(.vertical, 6)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .strokeBorder(Theme.hairline, lineWidth: 0.5))
        .padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 6)
    }

    private func handlePickedFile(
        _ result: Result<[URL], Error>) {
        // Build 29: cancelling the picker is silent, exactly
        // like the photo picker; only real failures reply.
        let urls: [URL]
        switch result {
        case .success(let picked):
            if picked.isEmpty { return }
            urls = picked
        case .failure(let error):
            let ns = error as NSError
            if AureaChatReply.isPickerCancellation(
                domain: ns.domain, code: ns.code) { return }
            engine.attachmentNotice(
                "ファイルを受け取れませんでした。もう一度選んでください。")
            return
        }
        if urls.count > AureaChatReply.maxAttachmentCount {
            engine.attachmentNotice(AureaChatReply.attachmentCountReply())
        }
        for url in urls.prefix(AureaChatReply.maxAttachmentCount) {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let name = url.lastPathComponent
            let size = (try? url.resourceValues(
                forKeys: [.fileSizeKey]))?.fileSize ?? 0
            prefs.appendHistory(fromUser: true, text: "📎 \(name)")
            if size > AureaChatReply.maxAttachmentBytes {
                engine.attachmentNotice(
                    AureaChatReply.attachmentTooLargeReply(name: name))
                continue
            }
            let ext = url.pathExtension.lowercased()
            let isImage = ["png", "jpg", "jpeg", "gif", "webp", "heic"]
                .contains(ext)
            var preview: String?
            if isImage, let data = try? Data(contentsOf: url),
               let ui = UIImage(data: data) {
                attachedImage = Image(uiImage: ui)
            } else if ["txt", "md", "csv", "json", "log"].contains(ext),
                      let text = try? String(contentsOf: url,
                                              encoding: .utf8) {
                // Secret-shaped text is masked before it is shown
                // back or persisted in history.
                preview = AureaSecretRedactor.redact(
                    String(text.prefix(2000)))
            }
            engine.attachment(name: name, isImage: isImage,
                              textPreview: preview)
        }
    }

    private func send() {
        // Empty draft while running = stop; typed text while
        // running = send and get the busy reply (build 29).
        if composerAction == .stop { engine.stopByUser(); return }
        let goal = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else { return }
        prefs.appendHistory(fromUser: true, text: goal)
        // A manual instruction starts a fresh conversation count.
        conversationTurns = 0
        draft = ""
        composerFocused = false
        engine.start(session: session, goal: goal)
    }

    // MARK: - Bottom nav (5)

    private var bottomNav: some View {
        HStack(spacing: 0) {
            navItem("チャット", "message.fill", selected: true) { composerFocused = true }
            navItem("音声", "waveform", selected: false, action: talk)
            navItem(active ? "停止" : "準備", active ? "stop.circle.fill" : "play.circle.fill",
                    selected: false, action: primary)
            navItem("履歴", "clock.arrow.circlepath", selected: false, action: openDetails)
            navItem("設定", "gearshape.fill", selected: false, action: openSettings)
        }
        .padding(.horizontal, 8).padding(.top, 6).padding(.bottom, 4)
        .background(Theme.surface)
        .overlay(alignment: .top) { Divider().overlay(Theme.hairline) }
    }

    private func navItem(_ title: String, _ icon: String, selected: Bool,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.title3)
                Text(title).font(.caption2.weight(selected ? .bold : .regular))
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(selected ? Aurea.goldDeep : Theme.ink2)
        }
        .accessibilityLabel(title)
    }

    // MARK: - Sheets

    private var menuSheet: some View {
        NavigationStack {
            List {
                Section {
                    Button(active ? "停止する" : "準備して待機する") {
                        showMenu = false; primary()
                    }
                    Button("音声で話す") { showMenu = false; talk() }
                }
                Section {
                    Button("セットアップ") { showMenu = false; openSetup() }
                    Button("詳細・履歴") { showMenu = false; openDetails() }
                    Button("承認と安全・ログイン") { showMenu = false; openSettings() }
                    Button("アフィリエイトコードのプレゼント（準備中）") {
                        showMenu = false; showGift = true
                    }
                }
            }
            .navigationTitle("メニュー")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }

    private var giftSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "gift.fill")
                    .font(.title2).foregroundStyle(Aurea.gold)
                Text("アフィリエイトコードをプレゼント")
                    .font(.headline).foregroundStyle(Theme.ink)
                Text("準備中")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Aurea.warn.opacity(0.18), in: Capsule())
                    .foregroundStyle(Aurea.warn)
            }
            Text("あなたの紹介コードを友だちにプレゼントできる機能を準備中です。コードの発行が始まったら、ここからそのまま共有できるようになります。")
                .font(.subheadline).foregroundStyle(Theme.ink2)
            Link(destination: URL(string: "https://aureaagent.com")!) {
                Label("aureaagent.com を開く", systemImage: "arrow.up.right.square")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(InstrumentKey(fill: Theme.hero))
            Button("閉じる") { showGift = false }
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Theme.ink2)
            Spacer(minLength: 0)
        }
        .padding(20)
        .background(Theme.paper)
        .presentationDetents([.height(320)])
        .presentationDragIndicator(.visible)
    }

    /// Approval sheet card: what will happen, the details, then decide.
    /// Nothing runs until 許可する is tapped (gate semantics unchanged).
    private func approvalSheet(_ pending: AureaAgentEngine.PendingApproval) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "shield.lefthalf.filled")
                    .foregroundStyle(Aurea.warn)
                Text("承認が必要です")
                    .font(.headline).foregroundStyle(Theme.ink)
                Spacer()
                Text(AureaApprovalSheetInfo.categoryJapanese(pending.category))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Aurea.warn)
            }
            Text("「\(pending.label)」を操作しようとしています。")
                .font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
            VStack(alignment: .leading, spacing: 6) {
                Label("許可するまで、この操作は実行されません", systemImage: "pause.circle")
                Label("承認するとこの操作だけを1回実行します", systemImage: "1.circle")
                Label("許可しないと、ここで作業を止めます", systemImage: "hand.raised")
                Label("パスワードの自動入力は、どの設定でも行いません", systemImage: "lock")
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    let remaining = AureaApprovalSheetInfo.remainingSeconds(
                        deadlineMs: pending.deadlineMs,
                        nowMs: Int64(Date().timeIntervalSince1970 * 1000))
                    Label("残り\(remaining)秒で自動的に却下されます",
                          systemImage: "timer")
                        .foregroundStyle(remaining <= 10 ? Theme.stop : Theme.ink2)
                }
            }
            .font(.subheadline).foregroundStyle(Theme.ink2)
            Spacer(minLength: 0)
            HStack(spacing: 12) {
                Button("許可しない") { engine.answerApproval(id: pending.id, false) }
                    .buttonStyle(InstrumentKey())
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("approval-deny")
                Button("許可する") { engine.answerApproval(id: pending.id, true) }
                    .buttonStyle(InstrumentKey(fill: Aurea.gold))
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("approval-allow")
            }
            .font(.subheadline.bold())
        }
        .padding(20)
        .background(Theme.paper)
    }
}
#endif
