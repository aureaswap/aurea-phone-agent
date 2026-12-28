// レビュー・コピー数・収益 (preparing) in-app screen,
// 2026-12-27. Real reviews/copies/revenue are 0 and shown
// as 0; no production API returns these yet. The split
// calculator really runs on-device with the PROPOSAL
// rates and is labelled as a calculation example only —
// no payout, charge or contract happens here.
import SwiftUI

struct AureaReviewsRevenueView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil
    @State private var grossInput = "1000"
    @State private var generationsInput = "2"
    @State private var resultLines: [String] = []

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    Text(AureaReviewsRevenue.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    summarySection
                    calculatorSection
                    rulesSection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaReviewsRevenue.title)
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
        .accessibilityIdentifier("reviews-revenue-sheet")
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image("VertFace")
                .resizable().scaledToFill()
                .frame(width: 36, height: 36)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(
                    Aurea.gold, lineWidth: 1.5))
                .accessibilityHidden(true)
            Text(AureaReviewsRevenue.title)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Spacer()
            Text(AureaReviewsRevenue.preparing)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(Capsule().fill(Aurea.gold))
        }
    }

    private var summarySection: some View {
        section("実績（実データ）") {
            let s = AureaReviewsRevenue.realSummary
            Text("レビュー：\(s.reviews)件")
                .font(.system(size: 15))
                .foregroundStyle(.white)
            Text("コピーした人数：\(s.copies)人")
                .font(.system(size: 15))
                .foregroundStyle(.white)
            Text("作成者の収益：\(s.revenueCredits)クレジット")
                .font(.system(size: 15))
                .foregroundStyle(.white)
            Text(AureaReviewsRevenue.totalRevenueLine(s))
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
        }
    }

    private var calculatorSection: some View {
        section("分配の試算（提案料率・計算例）") {
            field("実支払い（クレジット）", text: $grossInput)
                .keyboardType(.numberPad)
            field("系譜の世代数（0〜5）",
                  text: $generationsInput)
                .keyboardType(.numberPad)
            Button("試算する（付与ではありません）") {
                calculate()
            }
            .frame(minHeight: 48)
            ForEach(resultLines, id: \.self) { line in
                Text(line)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.gold)
            }
        }
    }

    private func calculate() {
        if emergencyStopped {
            notice = "緊急停止中です。試算も止めています。"
            return
        }
        let gross = Int(grossInput) ?? 0
        let generations = min(
            max(Int(generationsInput) ?? 0, 0),
            AureaAgentCopyRevenue.lineageMaxDepth)
        guard gross > 0 else {
            notice = "実支払いは1クレジット以上で"
                + "入力してください。無料分は分配対象外です。"
            return
        }
        var agents: [String: AureaAgentCopyRevenue.Agent] = [:]
        var parentId: String? = nil
        for i in stride(from: generations, through: 1,
                        by: -1) {
            let id = "ancestor\(i)"
            agents[id] = AureaAgentCopyRevenue.Agent(
                agentId: id, creatorId: "ancestor_creator\(i)",
                parentAgentId: i > 1
                    ? "ancestor\(i - 1)" : nil,
                published: true)
            if i == generations { parentId = id }
        }
        let agent = AureaAgentCopyRevenue.Agent(
            agentId: "agent", creatorId: "creator",
            parentAgentId: parentId, published: true)
        let split = AureaAgentCopyRevenue.split(
            agent: agent, agents: agents,
            payerId: "payer", grossCredits: gross)
        var lines = [
            "分配可能額：\(split.distributable)クレジット",
            "作成者：\(split.payouts["creator"] ?? 0)クレジット",
        ]
        // ancestor{generations} is the direct parent
        // (1世代前); ancestor1 is the oldest.
        for depth in 1...max(generations, 1)
        where generations > 0 {
            let key = "ancestor_creator"
                + "\(generations - depth + 1)"
            lines.append(
                "系譜\(depth)世代前："
                + "\(split.payouts[key] ?? 0)クレジット")
        }
        lines.append(
            "プラットフォーム：\(split.platform)クレジット")
        lines.append(
            "提案料率での計算例です。実際の付与は準備中です。")
        resultLines = lines
    }

    private var rulesSection: some View {
        section("表示と分配のルール") {
            ForEach(AureaReviewsRevenue.rules, id: \.0) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.0)
                        .font(.system(size: 15,
                                      weight: .semibold))
                        .foregroundStyle(.white)
                    Text(item.1)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func field(
        _ hint: String, text: Binding<String>
    ) -> some View {
        TextField(hint, text: text)
            .font(.system(size: 16))
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(Aurea.navy))
            .foregroundStyle(.white)
            .autocorrectionDisabled()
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
}
