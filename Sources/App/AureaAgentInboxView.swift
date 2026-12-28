// エージェント入力待ち (preparing) in-app screen.
// Real wiring is not connected: real sessions are 0,
// shown sessions are labelled サンプル, approving never
// executes anything real, QR camera scan is 準備中
// (code text is only validated on-device), and the
// relay state / fingerprint are labelled samples.
import SwiftUI

struct AureaAgentInboxView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    /// Real on-device tray (approvalWaiting /
    /// completed recorded by the engine). Samples
    /// below stay labelled サンプル.
    @ObservedObject private var prefs =
        AureaPhonePreferences.shared
    @State private var notice: String? = nil
    @State private var relay: AureaAgentInbox.RelayState =
        .notConnected
    @State private var approval: AureaAgentInbox.ApprovalRequest =
        AureaAgentInbox.sampleApproval(
            now: Date().timeIntervalSince1970)
    @State private var pairingCode = ""
    @State private var usedNonces: Set<String> = []

    private var waiting: [AureaAgentInbox.Session] {
        AureaAgentInbox.needsHuman(
            AureaAgentInbox.sampleSessions)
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
                        Text(AureaAgentInbox.title)
                            .font(.system(size: 22,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(AureaAgentInbox.preparing)
                            .font(.system(size: 12,
                                          weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Capsule()
                                .fill(Aurea.gold))
                    }
                    Text(AureaAgentInbox.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaAgentInbox.sampleLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Aurea.gold)

                    AureaRealFeedSection(
                        emergencyStopped: emergencyStopped,
                        fullList: false)
                    liveTraySection
                    AureaPhoneBackendSection(
                        kind: .inbox,
                        emergencyStopped: emergencyStopped)
                    rosterSection
                    inboxSection
                    pairingSection
                    relaySection
                    safetySection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaAgentInbox.title)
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

    /// Real tray: engine-recorded approvalWaiting /
    /// completed notices on this iPhone (real counts,
    /// including a real 0). Marking read is local
    /// only; approval itself stays in the approval
    /// card, never decided here.
    private var liveTraySection: some View {
        section(AureaAgentLiveTray.trayTitle) {
            Text(AureaAgentLiveTray.trayLine(prefs.notices))
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Aurea.gold)
            Text(AureaAgentLiveTray.trayNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            ForEach(Array(prefs.notices.reversed()
                .enumerated()), id: \.offset) { _, entry in
                HStack(alignment: .top, spacing: 8) {
                    Text(AureaNoticeInbox.label(entry))
                        .font(.system(size: 14,
                                      weight: entry.read
                                          ? .regular : .bold))
                        .foregroundStyle(entry.read
                            ? Aurea.muted : .white)
                        .frame(maxWidth: .infinity,
                               alignment: .leading)
                    Text(Date(timeIntervalSince1970:
                                  entry.at),
                         style: .time)
                        .font(.system(size: 12))
                        .foregroundStyle(Aurea.muted)
                }
                .padding(.vertical, 4)
            }
            if AureaAgentLiveTray.unreadCount(
                prefs.notices) > 0 {
                chip(AureaAgentLiveTray.markTrayReadLabel,
                     on: false) {
                    prefs.markNoticesRead()
                }
                .accessibilityIdentifier(
                    "agent-inbox-tray-mark-read")
            }
        }
    }

    private var rosterSection: some View {
        section("エージェント一覧") {
            Text("誰が動いていて、誰があなたを待っているかが"
                 + "一目で分かります。状態はサンプル表示で、"
                 + "残量は実データが取れるまで数字を出しません（準備中）。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            ForEach(AureaAgentInbox.rosterSorted()) { agent in
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: agent.colorHex))
                            .frame(width: 48, height: 48)
                        Text(agent.initial)
                            .font(.system(size: 18,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Circle()
                            .fill(Color(hex: AureaAgentInbox
                                .statusColorHex(agent.status)))
                            .frame(width: 13, height: 13)
                            .overlay(Circle().strokeBorder(
                                Aurea.navy, lineWidth: 2))
                            .offset(x: 17, y: 17)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(agent.name)
                                .font(.system(size: 16,
                                              weight: .bold))
                                .foregroundStyle(.white)
                            Text(agent.role)
                                .font(.system(size: 12))
                                .foregroundStyle(Aurea.muted)
                        }
                        Text(agent.status.needsHuman
                             ? "あなたが決める番です（サンプル）"
                             : (agent.status == .running
                                ? "作業中です（サンプル）"
                                : "待機中（サンプル）"))
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.muted)
                        Text("残量 —（準備中）")
                            .font(.system(size: 11))
                            .foregroundStyle(Aurea.muted)
                    }
                    Spacer()
                    Text(agent.status.label)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color(hex:
                            AureaAgentInbox
                                .statusColorHex(agent.status)))
                }
                .padding(.vertical, 8)
                .frame(minHeight: 64)
            }
        }
    }

    private var inboxSection: some View {
        section("入力待ち一覧") {
            Text("実在のセッションは0件です。下の"
                 + "\(AureaAgentInbox.sampleSessions.count)件は"
                 + "サンプルで、うち入力・承認待ちは"
                 + "\(waiting.count)件です。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            ForEach(AureaAgentInbox.sorted(
                AureaAgentInbox.sampleSessions)) { session in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(session.taskTitle)
                            .font(.system(
                                size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        Text(session.status.label)
                            .font(.system(size: 11,
                                          weight: .bold))
                            .foregroundStyle(
                                session.status.needsHuman
                                    ? Aurea.warn : Aurea.gold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .overlay(Capsule().strokeBorder(
                                Aurea.line, lineWidth: 1))
                    }
                    Text(session.agentName + "／サンプル")
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.gold)
                    Text(session.prompt)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    if session.status == .waitingApproval {
                        Text(approval.actionSummary)
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                        HStack(spacing: 8) {
                            chip("承認する（準備中）",
                                 on: true) {
                                decide(approve: true)
                            }
                            chip("拒否する", on: false) {
                                decide(approve: false)
                            }
                        }
                    } else if session.status == .waitingInput {
                        chip("返答する（準備中）", on: false) {
                            notice = emergencyStopped
                                ? "緊急停止中です。返答は送りません。"
                                : "実配線が終わるまで返答は"
                                    + "送りません（準備中）。"
                        }
                    }
                }
                .frame(maxWidth: .infinity,
                       alignment: .leading)
                .padding(.vertical, 6)
            }
        }
    }

    private func decide(approve: Bool) {
        let result = AureaAgentInbox.decide(
            request: approval, approve: approve,
            sessionStatus: .waitingApproval,
            emergencyStopped: emergencyStopped,
            relay: relay,
            now: Date().timeIntervalSince1970)
        approval = result.request
        notice = AureaAgentInbox.approvalNotice(
            result.gate, approve: approve)
    }

    private var pairingSection: some View {
        section("QRでペアリング") {
            Text(AureaAgentInbox.cameraNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            TextField("ペアリングコード（準備中）",
                      text: $pairingCode)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
                .autocorrectionDisabled(true)
                .textInputAutocapitalization(.never)
            HStack(spacing: 8) {
                chip("サンプルコードを入れる", on: false) {
                    pairingCode =
                        AureaAgentInbox.samplePairingCode(
                            now: Date()
                                .timeIntervalSince1970)
                }
                chip("コードを検証する", on: true) {
                    verifyPairing()
                }
            }
        }
    }

    private func verifyPairing() {
        let result = AureaAgentInbox.consumePairing(
            raw: pairingCode.trimmingCharacters(
                in: .whitespacesAndNewlines),
            usedNonces: usedNonces,
            emergencyStopped: emergencyStopped,
            now: Date().timeIntervalSince1970)
        usedNonces = result.usedNonces
        notice = AureaAgentInbox.pairingNotice(result.gate)
    }

    private var relaySection: some View {
        section("暗号化リレー") {
            HStack(spacing: 8) {
                Text("状態")
                    .font(.system(size: 15))
                    .foregroundStyle(Aurea.muted)
                Text(relay.label + "（サンプル状態）")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(
                        relay.canAct ? Aurea.gold : Aurea.warn)
                Spacer()
                Text(AureaAgentInbox.preparing)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Aurea.gold)
            }
            Text(relay.canAct
                 ? "接続中だけ承認できます（実接続は準備中）。"
                 : "接続されていない間は権限が遮断され、"
                    + "承認はできません。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Text("鍵フィンガープリント "
                 + AureaAgentInbox.sampleFingerprintLabel)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Text(AureaAgentInbox.sampleFingerprint)
                .font(.system(size: 14, design: .monospaced))
                .foregroundStyle(.white)
            HStack(spacing: 8) {
                chip("接続する（サンプル）", on: true) {
                    connectRelay()
                }
                chip("切断する", on: false) {
                    disconnectRelay()
                }
            }
        }
    }

    private func connectRelay() {
        if emergencyStopped {
            notice = "緊急停止中です。接続はしません。"
            return
        }
        relay = .connected
        notice = "サンプル状態を接続済みにしました。"
            + "実配線が終わるまで実接続はしません（準備中）。"
    }

    private func disconnectRelay() {
        relay = .disconnected
        approval = AureaAgentInbox.revokeAllOnDisconnect(
            [approval])[0]
        notice = "切断しました。権限は遮断され、"
            + "古い承認はすべて失効しました。"
    }

    private var safetySection: some View {
        section("安全") {
            ForEach(AureaAgentInbox.safety, id: \.0) { item in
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
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.line, lineWidth: 1))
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
