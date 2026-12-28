// AUREA Dive build 101: unified hub sheet -- mail,
// phone (preparing, paid-plan extra), friend chat,
// AI reply drafts and research on one screen. Each
// card routes to the existing surface (account /
// credits / shared space / draft inbox / composer);
// nothing is sent, called or booked from here. The
// AI draft is generated through the existing chat
// path and saved on-device as a waiting draft.
#if !LAB_PAD
import SwiftUI

struct AureaUnifiedHubView: View {
    @ObservedObject private var safety = AureaSafety.shared
    var close: () -> Void
    var openAccount: () -> Void
    var openCredits: () -> Void
    var openSharedSpace: () -> Void
    var openDraftInbox: () -> Void
    var research: (String) -> Void

    @State private var mail:
        AureaAccountLogic.MailState? = nil
    @State private var draftInput = ""
    @State private var draftBusy = false
    @State private var draftNotice = ""
    @State private var researchInput = ""
    @State private var researchNotice = ""
    @State private var inboxCount = ""

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(AureaUnifiedHub.title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.ink)
                    Text(AureaUnifiedHub.lead)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                    Text(AureaUnifiedHub.note)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                    if safety.emergencyStopped {
                        Text("緊急停止中です。下書き作成は"
                            + "できません。解除はメイン"
                            + "画面のバーから。")
                            .font(.subheadline
                                .weight(.semibold))
                            .foregroundStyle(Theme.stop)
                    }
                }
                ForEach(AureaUnifiedHub.channels,
                        id: \.rawValue) { channel in
                    card(channel)
                }
                Button("閉じる") { close() }
                    .frame(maxWidth: .infinity,
                           minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("unified-hub-sheet")
        .task { await refresh() }
    }

    private func card(
        _ channel: AureaUnifiedHub.Channel
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: channel.icon)
                    .foregroundStyle(Aurea.gold)
                Text(channel.heading)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(channel.pill)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true,
                               vertical: false)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        channel.isPreparing
                            ? Aurea.gold.opacity(0.25)
                            : Aurea.violet.opacity(0.18),
                        in: Capsule())
                    .foregroundStyle(Theme.ink)
            }
            Text(channel.detail)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            channelBody(channel)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(Theme.hairline, lineWidth: 0.5))
        .accessibilityIdentifier(
            "hub-\(channel.rawValue)")
    }

    @ViewBuilder
    private func channelBody(
        _ channel: AureaUnifiedHub.Channel
    ) -> some View {
        switch channel {
        case .mail:
            Text(AureaUnifiedHub.mailLine(mail))
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
            actionButton(channel.buttonLabel,
                         id: "hub-mail-open") {
                openAccount()
            }
        case .phone:
            actionButton(channel.buttonLabel,
                         id: "hub-phone-plans") {
                openCredits()
            }
        case .friend:
            actionButton(channel.buttonLabel,
                         id: "hub-friend-open") {
                openSharedSpace()
            }
        case .aiDraft:
            TextField("相手の文面を貼る"
                      + "（秘密情報は入れない）",
                      text: $draftInput, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("hub-draft-input")
            if !inboxCount.isEmpty {
                Text(inboxCount)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            if !draftNotice.isEmpty {
                Text(draftNotice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier(
                        "hub-draft-notice")
            }
            actionButton(
                draftBusy ? "下書きを作成中…"
                    : channel.buttonLabel,
                enabled: !draftBusy
                    && !safety.emergencyStopped,
                id: "hub-draft-make") {
                Task { await makeDraft() }
            }
            Button("下書き受け皿を見る") {
                openDraftInbox()
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(Theme.ink)
            .accessibilityIdentifier("hub-draft-inbox")
        case .research:
            TextField("調べたいこと",
                      text: $researchInput, axis: .vertical)
                .lineLimit(1...3)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier(
                    "hub-research-input")
            if !researchNotice.isEmpty {
                Text(researchNotice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink)
            }
            actionButton(channel.buttonLabel,
                         id: "hub-research-put") {
                if let text = AureaUnifiedHub
                    .researchComposerText(
                        topic: researchInput) {
                    research(text)
                } else {
                    researchNotice = "調べたいことを"
                        + "\(AureaUnifiedHub.maxResearchInput)"
                        + "文字以内で入れてください"
                        + "（秘密情報は入れない）。"
                }
            }
        }
    }

    private func actionButton(
        _ label: String, enabled: Bool = true,
        id: String, action: @escaping () -> Void
    ) -> some View {
        Button(label, action: action)
            .frame(maxWidth: .infinity, minHeight: 48)
            .buttonStyle(InstrumentKey(fill: Theme.hero))
            .disabled(!enabled)
            .accessibilityIdentifier(id)
    }

    private func refresh() async {
        mail = await AureaAccountClient().mailState()
        loadInboxCount()
    }

    private func loadInboxCount() {
        let items = AureaDraftInbox.expire(
            items: AureaDraftInbox.decode(
                UserDefaults.standard.string(
                    forKey: AureaDraftInbox.defaultsKey)),
            nowMs: Int64(
                Date().timeIntervalSince1970 * 1000))
        inboxCount = AureaDraftInbox.summary(items)
    }

    /// Generate through the existing chat path (only
    /// the pasted text, secret-guarded first) and save
    /// as a waiting draft. Approving never sends.
    private func makeDraft() async {
        if let reason = AureaUnifiedHub.draftBlockReason(
            text: draftInput,
            emergencyStopped: safety.emergencyStopped) {
            draftNotice = reason
            return
        }
        draftBusy = true
        draftNotice = ""
        let reply = await AureaServerClient().chat(
            AureaUnifiedHub.draftPrompt(text: draftInput),
            context: "")
        draftBusy = false
        guard let draft = AureaUnifiedHub
            .cleanedDraft(reply?.text) else {
            draftNotice = "下書きを作れませんでした。"
                + "接続を確認して、もう一度試して"
                + "ください。"
            return
        }
        let defaults = UserDefaults.standard
        let items = AureaDraftInbox.decode(
            defaults.string(
                forKey: AureaDraftInbox.defaultsKey))
        let nowMs = Int64(
            Date().timeIntervalSince1970 * 1000)
        guard let next = AureaDraftInbox.add(
            items: items, kind: .other, title: "AI返信",
            body: draft,
            emergencyStopped: safety.emergencyStopped,
            nowMs: nowMs) else {
            draftNotice = "下書きを保存できませんでした"
                + "（緊急停止・内容を確認）。"
            return
        }
        defaults.set(AureaDraftInbox.encode(next),
                     forKey: AureaDraftInbox.defaultsKey)
        draftInput = ""
        draftNotice = "下書きを作り、下書き受け皿に"
            + "入れました（承認待ち・承認後は自分のアプリで送信）。"
        loadInboxCount()
    }
}
#endif
