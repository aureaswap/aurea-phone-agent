// Auto affiliate plan dedicated screen (2026-12-26,
// 準備中): referral link (sample marked and blocked
// until a real code is issued), PR-first draft,
// the person's approval, then the OS share sheet.
// No automatic posting; emergency stop blocks
// sharing; results show real data or no numbers.
#if !LAB_PAD
import SwiftUI

struct AureaAutoAffiliateView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var link =
        AureaAutoAffiliate.linkState(
            realLink: nil, signedIn: false)
    @State private var resultsLines: [String] = [
        AureaAutoAffiliate.resultsPreparing]
    @State private var topic = ""
    @State private var draft = ""
    @State private var approved = false
    @State private var status: String? = nil

    private var gate: AureaAutoAffiliate.ShareGate {
        AureaAutoAffiliate.shareGate(
            emergencyStopped: emergencyStopped,
            approved: approved, link: link, draft: draft)
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        Text(AureaAutoAffiliate.title)
                            .font(.system(size: 20,
                                          weight: .bold))
                            .foregroundStyle(.white)
                        Text(AureaAutoAffiliate.preparing)
                            .font(.system(size: 12,
                                          weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Capsule()
                                .fill(Aurea.gold))
                    }
                    Text(AureaAutoAffiliate.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(link.line)
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                        .textSelection(.enabled)
                        .accessibilityIdentifier(
                            "auto-affiliate-link")
                    VStack(alignment: .leading,
                           spacing: 4) {
                        ForEach(resultsLines, id: \.self) {
                            Text($0)
                                .font(.system(size: 14))
                                .foregroundStyle(.white)
                        }
                    }
                    .accessibilityIdentifier(
                        "auto-affiliate-results")
                    Text(AureaAutoAffiliate.noGuarantee)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)

                    TextField("投稿のテーマ（任意）",
                              text: $topic)
                        .font(.system(size: 16))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 48)
                        .background(RoundedRectangle(
                            cornerRadius: 12)
                            .fill(Aurea.card))
                        .overlay(RoundedRectangle(
                            cornerRadius: 12)
                            .strokeBorder(Aurea.line,
                                          lineWidth: 1))
                        .autocorrectionDisabled()
                    Button {
                        generate()
                    } label: {
                        Text(AureaAutoAffiliate
                            .generateLabel)
                            .font(.system(size: 15,
                                          weight: .semibold))
                            .frame(maxWidth: .infinity,
                                   minHeight: 48)
                    }
                    .accessibilityIdentifier(
                        "auto-affiliate-generate")

                    TextEditor(text: $draft)
                        .font(.system(size: 16))
                        .frame(minHeight: 120)
                        .padding(8)
                        .background(RoundedRectangle(
                            cornerRadius: 12)
                            .fill(Aurea.card))
                        .overlay(RoundedRectangle(
                            cornerRadius: 12)
                            .strokeBorder(Aurea.line,
                                          lineWidth: 1))
                        .onChange(of: draft) { _, _ in
                            approved = false
                        }
                        .accessibilityIdentifier(
                            "auto-affiliate-draft")
                    Text("PR表記は先頭に固定され、"
                         + "消しても共有時に戻ります。")
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)

                    Toggle(AureaAutoAffiliate.approveLabel,
                           isOn: $approved)
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                        .frame(minHeight: 48)
                        .accessibilityIdentifier(
                            "auto-affiliate-approve")

                    if gate == .ready {
                        // Person-approved only: OS share
                        // sheet, never an automatic post.
                        ShareLink(item:
                            AureaAutoAffiliate
                                .shareText(draft)) {
                            Text(AureaAutoAffiliate
                                .shareLabel)
                                .font(.system(size: 15,
                                              weight: .bold))
                                .frame(maxWidth: .infinity,
                                       minHeight: 48)
                        }
                        .buttonStyle(
                            InstrumentKey(fill: Aurea.gold))
                        .accessibilityIdentifier(
                            "auto-affiliate-share")
                    } else {
                        Button {
                            status = AureaAutoAffiliate
                                .gateNotice(gate)
                        } label: {
                            Text(AureaAutoAffiliate
                                .shareLabel)
                                .font(.system(size: 15,
                                              weight: .bold))
                                .frame(maxWidth: .infinity,
                                       minHeight: 48)
                        }
                        .buttonStyle(
                            InstrumentKey(fill: Aurea.card))
                        .accessibilityIdentifier(
                            "auto-affiliate-share-blocked")
                    }
                    if let status {
                        Text(status)
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.muted)
                    }
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaAutoAffiliate.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .task { await load() }
        }
        .accessibilityIdentifier("auto-affiliate-sheet")
    }

    private func generate() {
        if let made = AureaAutoAffiliate.makeDraft(
            topic: topic, link: link) {
            draft = made
            approved = false
            status = "下書きを作りました。"
                + "内容を確認して承認してください。"
        } else {
            status = AureaAutoAffiliate.gateNotice(
                .blockedInvalidDraft)
        }
    }

    private func load() async {
        let account = AureaAccountClient()
        var realLink: String? = nil
        if case .issued(_, let issued) =
            await account.affiliateState() {
            realLink = issued
        }
        link = AureaAutoAffiliate.linkState(
            realLink: realLink,
            signedIn: AureaKeychain.signedIn)
        let results = await AureaServiceHubClient()
            .affiliateState()
        resultsLines = AureaAutoAffiliate
            .resultsLines(results)
        if draft.isEmpty {
            draft = AureaAutoAffiliate.makeDraft(
                topic: "", link: link) ?? ""
            approved = false
        }
    }
}
#endif
