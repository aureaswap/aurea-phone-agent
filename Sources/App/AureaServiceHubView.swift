// サービス入口 in-app screen (2026-12-26): real
// points / EXP / check-in, Market & Works orders
// and sales, affiliate revenue (login required,
// real server values only, 0件 when none).
// Dedicated PC and agent team stay 準備中 with an
// application form only (no contract, no charge).
#if !LAB_PAD
import SwiftUI

struct AureaServiceHubView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @Environment(\.openURL) private var openURL
    @State private var pointsLines: [String] = ["読み込み中…"]
    @State private var marketLines: [String] = ["読み込み中…"]
    @State private var worksLines: [String] = ["読み込み中…"]
    @State private var affiliateLines: [String] = ["読み込み中…"]
    @State private var checkinNotice: String? = nil
    @State private var claiming = false
    @State private var showAutoAffiliate = false

    private let client = AureaServiceHubClient()

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(AureaServiceHub.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)

                    section("ポイント・EXP・チェックイン",
                            preparing: false) {
                        lines(pointsLines)
                        Button {
                            claim()
                        } label: {
                            Text(claiming
                                 ? "受け取り中…"
                                 : AureaServiceHub.checkinLabel)
                                .font(.system(size: 15,
                                              weight: .bold))
                                .frame(maxWidth: .infinity,
                                       minHeight: 48)
                        }
                        .buttonStyle(
                            InstrumentKey(fill: Aurea.gold))
                        .disabled(claiming)
                        .accessibilityIdentifier(
                            "service-hub-checkin")
                        if let checkinNotice {
                            Text(checkinNotice)
                                .font(.system(size: 13))
                                .foregroundStyle(Aurea.muted)
                        }
                        Button("公式ページを開く") {
                            if let url = URL(string:
                                "https://aureaswap.com/rewards") {
                                openURL(url)
                            }
                        }
                        .font(.system(size: 14,
                                      weight: .semibold))
                        .frame(minHeight: 44)
                    }

                    section("Market 注文・売上",
                            preparing: false) {
                        lines(marketLines)
                    }
                    section("Works 注文・売上",
                            preparing: false) {
                        lines(worksLines)
                    }
                    section("アフィリエイト収益",
                            preparing: false) {
                        lines(affiliateLines)
                    }
                    section(AureaAutoAffiliate.title,
                            preparing: true) {
                        Text(AureaAutoAffiliate.note)
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.muted)
                        Text(AureaAutoAffiliate.noGuarantee)
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.muted)
                        Button {
                            showAutoAffiliate = true
                        } label: {
                            Text("自動アフィリエイトプランを開く"
                                 + "（準備中）")
                                .font(.system(size: 15,
                                              weight: .bold))
                                .frame(maxWidth: .infinity,
                                       minHeight: 48)
                        }
                        .buttonStyle(
                            InstrumentKey(fill: Aurea.gold))
                        .accessibilityIdentifier(
                            "auto-affiliate-open")
                    }

                    section("仮想デビットカード",
                            preparing: true) {
                        // Card visual only. No issuance,
                        // no charge, no real number.
                        VStack(alignment: .leading,
                               spacing: 10) {
                            HStack {
                                Text("AUREA")
                                    .font(.system(
                                        size: 18,
                                        weight: .heavy))
                                    .foregroundStyle(
                                        Aurea.gold)
                                Spacer()
                                Text("準備中")
                                    .font(.system(
                                        size: 12,
                                        weight: .bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(
                                        Capsule().fill(
                                            Color.purple
                                                .opacity(0.85)))
                                    .foregroundStyle(.white)
                            }
                            Text("•••• •••• •••• ••••")
                                .font(.system(
                                    size: 17,
                                    weight: .semibold,
                                    design: .monospaced))
                                .foregroundStyle(.white)
                            Text("VIRTUAL DEBIT")
                                .font(.system(size: 11,
                                              weight: .bold))
                                .foregroundStyle(
                                    Aurea.muted)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity,
                               alignment: .leading)
                        .background(
                            RoundedRectangle(
                                cornerRadius: 16)
                                .fill(LinearGradient(
                                    colors: [
                                        Color(red: 0.05,
                                              green: 0.06,
                                              blue: 0.16),
                                        Color(red: 0.24,
                                              green: 0.10,
                                              blue: 0.42)],
                                    startPoint: .topLeading,
                                    endPoint:
                                        .bottomTrailing))
                                .overlay(
                                    RoundedRectangle(
                                        cornerRadius: 16)
                                        .stroke(
                                            Aurea.gold
                                                .opacity(0.7),
                                            lineWidth: 1.5)))
                        .accessibilityIdentifier(
                            "virtual-debit-card")
                        Text("アプリ内で使える仮想"
                             + "デビットカードを準備中です。"
                             + "まだ発行・課金は"
                             + "行っていません。")
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.muted)
                        Button("デビットカード申請ページを開く"
                               + "（準備中）") {
                            if let url = URL(string:
                                "https://tools.aureaswap.com/card") {
                                openURL(url)
                            }
                        }
                        .font(.system(size: 14,
                                      weight: .semibold))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier(
                            "virtual-debit-apply")
                    }

                    AureaServiceApplySection(
                        title: "専用PC",
                        plans: AureaServiceHub
                            .dedicatedPcPlans,
                        emergencyStopped: emergencyStopped)
                    AureaServiceApplySection(
                        title: "エージェントチーム",
                        plans: [AureaServiceHub.agentTeamPlan],
                        emergencyStopped: emergencyStopped)

                    Button("再読み込み") {
                        Task { await load() }
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .accessibilityIdentifier(
                        "service-hub-reload")
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaServiceHub.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .task { await load() }
            .sheet(isPresented: $showAutoAffiliate) {
                AureaAutoAffiliateView(
                    emergencyStopped: emergencyStopped,
                    close: { showAutoAffiliate = false })
            }
        }
        .accessibilityIdentifier("service-hub-sheet")
    }

    private func lines(_ rows: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(rows, id: \.self) { row in
                Text(row)
                    .font(.system(size: 14))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity,
                           alignment: .leading)
            }
        }
    }

    private func section(
        _ title: String, preparing: Bool,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                if preparing {
                    Text(AureaServiceHub.preparing)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Aurea.gold))
                }
            }
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.line, lineWidth: 1))
    }

    private func load() async {
        guard client.signedIn else {
            pointsLines = [AureaServiceHub.signInLine]
            marketLines = [AureaServiceHub.signInLine]
            worksLines = [AureaServiceHub.signInLine]
            affiliateLines = [AureaServiceHub.signInLine]
            return
        }
        pointsLines = ["読み込み中…"]
        marketLines = ["読み込み中…"]
        worksLines = ["読み込み中…"]
        affiliateLines = ["読み込み中…"]
        let rewards = await client.rewardsState()
        let market = await client.ordersSummary(site: "market")
        let works = await client.ordersSummary(site: "works")
        let affiliate = await client.affiliateState()
        pointsLines = AureaServiceHub.rewardsLines(rewards)
        marketLines = AureaServiceHub.ordersLines(market)
        worksLines = AureaServiceHub.ordersLines(works)
        affiliateLines = AureaServiceHub
            .affiliateLines(affiliate)
    }

    private func claim() {
        if emergencyStopped {
            checkinNotice =
                "緊急停止中です。受け取りはしません。"
            return
        }
        guard client.signedIn else {
            checkinNotice = AureaServiceHub.signInLine
            return
        }
        claiming = true
        Task {
            checkinNotice = await client.claimCheckin()
            claiming = false
            await load()
        }
    }
}

/// Application-only section (準備中): records one
/// service_applications row; no contract, no charge.
private struct AureaServiceApplySection: View {
    let title: String
    let plans: [AureaServiceHub.ApplyPlan]
    var emergencyStopped: Bool = false
    @State private var selectedId: String = ""
    @State private var name = ""
    @State private var email = ""
    @State private var notes = ""
    @State private var status: String? = nil
    @State private var sending = false

    private var selected: AureaServiceHub.ApplyPlan {
        plans.first { $0.id == selectedId } ?? plans[0]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                Text(AureaServiceHub.preparing)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Aurea.gold))
            }
            ForEach(plans) { plan in
                if plans.count > 1 {
                    Button {
                        selectedId = plan.id
                    } label: {
                        Text(plan.line)
                            .font(.system(size: 14,
                                          weight: .semibold))
                            .foregroundStyle(
                                selected.id == plan.id
                                    ? Color.black : .white)
                            .frame(maxWidth: .infinity,
                                   minHeight: 48,
                                   alignment: .leading)
                            .padding(.horizontal, 12)
                            .background(
                                RoundedRectangle(
                                    cornerRadius: 999)
                                    .fill(selected.id == plan.id
                                        ? Aurea.gold
                                        : Aurea.card))
                            .overlay(
                                RoundedRectangle(
                                    cornerRadius: 999)
                                    .strokeBorder(
                                        Aurea.line,
                                        lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(plan.line)
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                }
            }
            Text(AureaServiceHub.applyNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            field("お名前", text: $name)
            field("メールアドレス", text: $email)
            field("備考（任意）", text: $notes)
            Button {
                send()
            } label: {
                Text(sending ? "送信中…" : "申込を送る")
                    .font(.system(size: 15, weight: .bold))
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
            }
            .buttonStyle(InstrumentKey(fill: Aurea.gold))
            .disabled(sending)
            if let status {
                Text(status)
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.muted)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.line, lineWidth: 1))
        .onAppear {
            if selectedId.isEmpty {
                selectedId = plans[0].id
            }
        }
    }

    private func field(
        _ label: String, text: Binding<String>
    ) -> some View {
        TextField(label, text: text)
            .font(.system(size: 16))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(Aurea.navy))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Aurea.line, lineWidth: 1))
            .autocorrectionDisabled()
    }

    private func send() {
        if emergencyStopped {
            status = "緊急停止中です。申込は送りません。"
            return
        }
        guard AureaServiceHub.validApplyInput(
            name: name, email: email) else {
            status = "お名前とメールアドレスを入力してください。"
            return
        }
        sending = true
        let plan = selected
        Task {
            let ok = await AureaServiceHubClient().apply(
                plan: plan, name: name, email: email,
                notes: notes)
            status = ok
                ? AureaServiceHub.applyOk
                : AureaServiceHub.applyFail
            sending = false
        }
    }
}
#endif
