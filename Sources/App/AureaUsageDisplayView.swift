// 利用枠・学習・収益 big-number cards on the profile
// screen (2026-12-26 user order), right under the plan
// card: 無料プラン使用率 + bar + reset date, 追加の
// クレジット残り, 学習した知識件数・トークン数
// (public ai-learning-history.json), コピー収益金額・
// コピー人数 (real 0 / 0, 準備中) and 話して貯まる
// 残高. Real numbers only; anything unreadable shows
// "—" and a real 0 shows as 0 (AureaUsageDisplay).
#if !LAB_PAD
import SwiftUI

struct AureaUsageDisplayView: View {
    var openTalkCashback: () -> Void = {}
    @State private var plan: AureaPlanCard.State? = nil
    @State private var learning:
        AureaUsageDisplay.Learning? = nil
    @State private var learningTried = false
    @State private var talk:
        AureaTalkCashback.SummaryState? = nil

    private var display: AureaUsageDisplay.PlanDisplay {
        AureaUsageDisplay.planDisplay(plan)
    }
    private var talkDisplay:
        AureaUsageDisplay.TalkDisplay {
        AureaUsageDisplay.talkDisplay(talk)
    }

    var body: some View {
        VStack(alignment: .leading,
               spacing: AureaReadable.cardGap) {
            HStack(spacing: 10) {
                Text(AureaUsageDisplay.title)
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                AureaReadablePill(
                    text: AureaUsageDisplay.preparing)
            }
            planCard
            HStack(alignment: .top,
                   spacing: AureaReadable.cardGap) {
                bigCard(
                    icon: "books.vertical.fill",
                    label: "学習した知識",
                    value: learningValue(
                        learning?.knowledgeText),
                    unit: "件",
                    sub: learningSub,
                    identifier: "usage-knowledge")
                bigCard(
                    icon: "text.book.closed.fill",
                    label: "学習したトークン",
                    value: learningValue(
                        learning?.tokenText),
                    unit: "トークン",
                    sub: tokenSub,
                    identifier: "usage-tokens")
            }
            HStack(alignment: .top,
                   spacing: AureaReadable.cardGap) {
                bigCard(
                    icon: "doc.on.doc.fill",
                    label: "コピー収益",
                    value: AureaUsageDisplay
                        .copyRevenueText,
                    unit: "クレジット",
                    sub: "準備中・まだ収益はありません",
                    identifier: "usage-copy-revenue")
                bigCard(
                    icon: "person.2.fill",
                    label: "コピーした人数",
                    value: AureaUsageDisplay
                        .copyPeopleText,
                    unit: "人",
                    sub: "準備中・まだコピーはありません",
                    identifier: "usage-copy-people")
            }
            talkCard
            Text(AureaUsageDisplay.copyNote)
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.ink2)
                .lineLimit(3)
        }
        .accessibilityIdentifier("usage-display")
        .task { await load() }
    }

    // MARK: - Plan / credits

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline,
                   spacing: 10) {
                label("無料プラン")
                Spacer(minLength: 0)
                if let remaining =
                    display.weeklyRemainingText {
                    Text(remaining)
                        .font(.system(size: 13,
                                      weight: .bold))
                        .foregroundStyle(Theme.ink2)
                        .lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                }
            }
            HStack(alignment: .firstTextBaseline,
                   spacing: 6) {
                bigValue(display.weeklyPctText)
                    .accessibilityIdentifier(
                        "usage-free-pct")
                Text("使用済み")
                    .font(.system(size: 14,
                                  weight: .bold))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
            }
            if let fraction = display.weeklyFraction {
                bar(fraction: fraction,
                    identifier: "usage-free-bar")
            }
            Text(display.resetLine)
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
                .padding(.top, 6)
                .accessibilityIdentifier("usage-reset")

            Divider().padding(.vertical, 12)

            label("追加のクレジット　残り")
            HStack(alignment: .firstTextBaseline,
                   spacing: 6) {
                bigValue(display.balanceText)
                    .accessibilityIdentifier(
                        "usage-credits")
                Text("クレジット")
                    .font(.system(size: 14,
                                  weight: .bold))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
            }
            Text(display.balanceSub)
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
                .padding(.top, 4)
        }
        .padding(.horizontal, AureaReadable.screenPadding)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .aureaReadableCard(plan: true)
    }

    // MARK: - Talk balance

    private var talkCard: some View {
        Button(action: openTalkCashback) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    label("話して貯まる残高")
                    Spacer(minLength: 0)
                    AureaReadablePill(
                        text: AureaUsageDisplay.preparing)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 15,
                                      weight: .bold))
                        .foregroundStyle(Theme.ink2)
                }
                HStack(alignment: .firstTextBaseline,
                       spacing: 6) {
                    bigValue(talkDisplay.valueText)
                        .accessibilityIdentifier(
                            "usage-talk-balance")
                    Text("貢献度")
                        .font(.system(size: 14,
                                      weight: .bold))
                        .foregroundStyle(Theme.ink2)
                        .lineLimit(1)
                }
                Text(talkDisplay.subLine)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(2)
                    .padding(.top, 4)
            }
            .padding(.horizontal,
                     AureaReadable.screenPadding)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity,
                   alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .aureaReadableCard()
        .accessibilityLabel("話して貯まる残高")
    }

    // MARK: - Pieces

    private func bigCard(
        icon: String, label text: String,
        value: String, unit: String, sub: String,
        identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 15,
                                  weight: .semibold))
                    .foregroundStyle(AureaReadable.gold)
                Text(text)
                    .font(.system(size: 13,
                                  weight: .bold))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            HStack(alignment: .firstTextBaseline,
                   spacing: 4) {
                Text(value)
                    .font(.system(size: 30,
                                  weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Text(unit)
                    .font(.system(size: 12,
                                  weight: .bold))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
                    .fixedSize(horizontal: true,
                               vertical: false)
            }
            Text(sub)
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .frame(maxWidth: .infinity,
               alignment: .leading)
        .aureaReadableCard()
        .accessibilityIdentifier(identifier)
        .accessibilityLabel("\(text) \(value)\(unit)")
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(Theme.ink)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }

    private func bigValue(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 40, weight: .heavy))
            .foregroundStyle(AureaReadable.gold)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private func bar(fraction: Double,
                     identifier: String) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.ink.opacity(0.12))
                Capsule()
                    .fill(LinearGradient(
                        colors: [AureaReadable.purple,
                                 AureaReadable.gold],
                        startPoint: .leading,
                        endPoint: .trailing))
                    .frame(width: geo.size.width
                           * min(max(fraction, 0), 1))
            }
        }
        .frame(height: 12)
        .padding(.top, 8)
        .accessibilityIdentifier(identifier)
    }

    private func learningValue(_ text: String?)
        -> String {
        if let text { return text }
        return learningTried
            ? AureaUsageDisplay.placeholder : "…"
    }

    private var learningSub: String {
        if let learning { return learning.asOfLine }
        return learningTried
            ? "接続後に表示" : "読み込んでいます…"
    }

    private var tokenSub: String {
        guard let learning else { return learningSub }
        if learning.tokenCount != nil {
            return learning.tokenExactText
                + "トークン（目安）・"
                + learning.asOfLine
        }
        return learning.asOfLine
    }

    // MARK: - Loading (real sources only)

    private func load() async {
        async let planState = AureaAccountClient()
            .planCardState()
        async let talkState = AureaTalkCashbackClient()
            .summary()
        async let learningState = Self.fetchLearning()
        plan = await planState
        talk = await talkState
        learning = await learningState
        learningTried = true
    }

    /// Public learning history; any failure stays nil
    /// so the cards show "—", never an invented count.
    private static func fetchLearning() async
        -> AureaUsageDisplay.Learning? {
        guard let url = URL(
            string: AureaUsageDisplay
                .learningHistoryURL) else { return nil }
        var request = URLRequest(
            url: url, timeoutInterval: 20)
        request.cachePolicy =
            .reloadIgnoringLocalCacheData
        do {
            let (data, response) =
                try await URLSession.shared.data(
                    for: request)
            let code = (response as? HTTPURLResponse)?
                .statusCode ?? 0
            guard (200...299).contains(code) else {
                return nil
            }
            return AureaUsageDisplay
                .parseLearningHistory(data)
        } catch {
            return nil
        }
    }
}
#endif
