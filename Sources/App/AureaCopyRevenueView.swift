// コピー収益分配 sheet (2026-12-27): dedicated
// screen for the copyRevenue menu item, which used
// to open a 準備中 alert only while
// AureaAgentCopyRevenue sat in Core with no screen.
// Measured live 2026-12-27: /api/preparing/status
// has no copy-revenue key and no dedicated endpoint
// was found, rates are still proposals, so this
// sheet explains the scheme, lists the proposal
// rates as proposals, and runs the real split()
// math as a labelled trial calculation. Publishing,
// copying and payout do not execute; nothing is
// sent, so no approval gate is needed yet — when a
// real publish/copy/payout action lands it must go
// through the approval card and emergency stop.
#if !LAB_PAD
import SwiftUI

struct AureaCopyRevenueView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var grossText = "100"
    @State private var result:
        AureaAgentCopyRevenue.Split? = nil
    @State private var inputError: String? = nil

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(AureaAgentCopyRevenue.title)
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    AureaReadablePill(
                        text: AureaAgentCopyRevenue
                            .preparing)
                    Spacer(minLength: 0)
                    Button("閉じる") { close() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                        .frame(minWidth: 44, minHeight: 44)
                        .accessibilityIdentifier(
                            "copy-revenue-close")
                }
                Text(AureaAgentCopyRevenue.note)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                proposalSection
                simulationSection
                if emergencyStopped {
                    Text("緊急停止中です。"
                         + "公開・コピー・受け取りの"
                         + "送信は全て止まっています。")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Aurea.warn)
                }
            }
            .padding(16)
        }
        .background(Theme.paper.ignoresSafeArea())
        .accessibilityIdentifier("copy-revenue-sheet")
    }

    private var proposalSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("分配率（提案・未確定）")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.ink)
            ForEach(AureaAgentCopyRevenue.proposalLines,
                    id: \.self) { line in
                Text(line)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            Text(AureaAgentCopyRevenue.proposalNote)
                .font(.caption)
                .foregroundStyle(Theme.ink2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Theme.surface,
            in: RoundedRectangle(
                cornerRadius: 16, style: .continuous))
    }

    private var simulationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("分配の試算（残高には入りません）")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.ink)
            Text("有料で使われた金額（クレジット）を"
                 + "入れると、提案率での分配を試算します。"
                 + "コピー元がいない場合の計算です。")
                .font(.caption)
                .foregroundStyle(Theme.ink2)
            HStack(spacing: 8) {
                TextField("100", text: $grossText)
                    .keyboardType(.numberPad)
                    .font(.system(size: 16))
                    .padding(10)
                    .background(
                        Theme.paper,
                        in: RoundedRectangle(
                            cornerRadius: 12,
                            style: .continuous))
                    .accessibilityIdentifier(
                        "copy-revenue-gross-field")
                Button("試算する") { simulate() }
                    .font(.subheadline.weight(.semibold))
                    .frame(minWidth: 88, minHeight: 48)
                    .accessibilityIdentifier(
                        "copy-revenue-simulate")
            }
            if let inputError {
                Text(inputError)
                    .font(.footnote)
                    .foregroundStyle(Aurea.warn)
            }
            if let result {
                Text("分配対象: "
                     + "\(result.distributable)クレジット")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text("作成者へ: "
                     + "\(creatorPayout(result))"
                     + "クレジット（試算）")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text("プラットフォームへ: "
                     + "\(result.platform)クレジット"
                     + "（試算）")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text(AureaAgentCopyRevenue
                    .reasonText(result.reason))
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Theme.surface,
            in: RoundedRectangle(
                cornerRadius: 16, style: .continuous))
    }

    private func creatorPayout(
        _ split: AureaAgentCopyRevenue.Split
    ) -> Int {
        split.payouts.values.reduce(0, +)
    }

    private func simulate() {
        guard let gross = AureaAgentCopyRevenue
            .normalizedGross(grossText) else {
            result = nil
            inputError = "0以上の整数"
                + "（クレジット）を入力してください。"
            return
        }
        inputError = nil
        result = AureaAgentCopyRevenue.simulate(
            grossCredits: gross)
    }
}
#endif
