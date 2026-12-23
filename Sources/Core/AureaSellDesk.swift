// AUREA Dive build 81: AIを動かす / 自動出品下書き /
// 作って売る導線 / 販売デスク / エージェント決済を
// プラットフォームではなくスマホAIアプリの中に入れる
// (user correction 2026-12-24). Pure logic only.
// Nothing here publishes, posts, replies or pays for
// real: drafts wait for the owner's confirmation, the
// Market / Works handoff is 準備中, and agent payment
// records approvals only (実支払いなし・準備中).
import Foundation

/// ① AIを動かす一覧: seven kinds of work the owner can
/// start / stop from inside the app. Starting needs an
/// approval step first, and nothing can start while
/// emergency stop is engaged.
enum AureaRunAi {
    static let menuLabel = "AIを動かす・販売デスク（準備中）"
    static let title = "AIを動かす・販売デスク"

    enum Kind: String, CaseIterable, Codable {
        case make, list, post, reply, pc, research, summarize
        var label: String {
            switch self {
            case .make: return "作る"
            case .list: return "出品する"
            case .post: return "投稿する"
            case .reply: return "返信する"
            case .pc: return "PCを操作する"
            case .research: return "調べる"
            case .summarize: return "まとめる"
            }
        }
        var detail: String {
            switch self {
            case .make:
                return "商品・文章・画像の下書きを作ります"
            case .list:
                return "出品の下書きを作ります（公開はしません）"
            case .post:
                return "SNS投稿の下書きを作ります（投稿はしません）"
            case .reply:
                return "返信の下書きを作ります（送信はしません）"
            case .pc:
                return "スマホPC連動でPCの作業を頼みます（準備中）"
            case .research:
                return "調べて要点をまとめます"
            case .summarize:
                return "長い内容を短くまとめます"
            }
        }
        /// Outward-facing kinds always need the owner to
        /// confirm the draft before anything leaves.
        var needsDraftConfirm: Bool {
            switch self {
            case .list, .post, .reply: return true
            case .make, .pc, .research, .summarize:
                return false
            }
        }
    }

    enum Status: String, Codable {
        case idle, waitingApproval, running, stopped, done
        var label: String {
            switch self {
            case .idle: return "待機中"
            case .waitingApproval: return "承認待ち"
            case .running: return "実行中（準備中）"
            case .stopped: return "停止中"
            case .done: return "終わりました"
            }
        }
    }

    /// Start is refused while emergency stop is on.
    static func canStart(emergencyStopped: Bool,
                         status: Status) -> Bool {
        !emergencyStopped && status != .running
            && status != .waitingApproval
    }
    static func startBlockReason(
        emergencyStopped: Bool) -> String? {
        emergencyStopped
            ? "緊急停止中は開始できません。"
                + "緊急停止を解除してから開始してください。"
            : nil
    }
    /// Every start passes the approval step first.
    static func statusAfterStartRequest() -> Status {
        .waitingApproval
    }
    static func statusAfterApproval(
        approved: Bool) -> Status {
        approved ? .running : .stopped
    }
    static func statusAfterStop() -> Status { .stopped }
    static let approvalNote =
        "開始前に承認カードで確認します。"
        + "出品・投稿・返信は下書きまでで、"
        + "あなたの確認なしに公開・送信しません。"
}

/// ② 自動出品下書き: AI draft -> owner confirmation ->
/// Market / Works handoff (準備中). Publishing without
/// confirmation is impossible by construction: the
/// handoff state is reachable only from confirmed.
enum AureaListingDraft {
    enum Destination: String, CaseIterable, Codable {
        case market, works
        var label: String {
            self == .market ? "Market" : "Works"
        }
    }
    enum Stage: String, Codable {
        case drafting, waitingConfirm, confirmed,
             handedOff
        var label: String {
            switch self {
            case .drafting: return "下書き作成中"
            case .waitingConfirm: return "あなたの確認待ち"
            case .confirmed: return "確認済み"
            case .handedOff:
                return "引き継ぎ済み（準備中）"
            }
        }
    }
    struct Draft: Codable, Equatable {
        var title: String
        var detail: String
        var priceUSD: Double?
        var destination: Destination
        var stage: Stage
    }
    static let maxTitle = 80
    static let maxDetail = 1000

    static func makeDraft(title: String, detail: String,
                          priceUSD: Double?,
                          destination: Destination)
        -> Draft? {
        let t = title.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let d = detail.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !t.isEmpty, t.count <= maxTitle,
              d.count <= maxDetail else { return nil }
        if let priceUSD,
           !(priceUSD.isFinite && priceUSD > 0) {
            return nil
        }
        return Draft(title: t, detail: d,
                     priceUSD: priceUSD,
                     destination: destination,
                     stage: .waitingConfirm)
    }
    /// Owner confirmation is the only way forward.
    static func confirm(_ draft: Draft) -> Draft? {
        guard draft.stage == .waitingConfirm
        else { return nil }
        var next = draft
        next.stage = .confirmed
        return next
    }
    /// Handoff to Market / Works needs a confirmed
    /// draft; the real handoff itself is 準備中, so
    /// this only records the intent on-device.
    static func handOff(_ draft: Draft) -> Draft? {
        guard draft.stage == .confirmed else { return nil }
        var next = draft
        next.stage = .handedOff
        return next
    }
    static let handoffNote =
        "Market / Worksへの引き継ぎは準備中です。"
        + "あなたの確認なしに公開されることは"
        + "ありません。"
    static func priceLine(_ draft: Draft) -> String {
        guard let price = draft.priceUSD else {
            return "価格: 未定（提案は販売デスクで）"
        }
        return "価格: $\(formatUSD(price))"
    }
    static func formatUSD(_ value: Double) -> String {
        value == value.rounded()
            ? String(Int(value))
            : String(format: "%.2f", value)
    }
}

/// ③ 作って売る導線: eight stages with on-device
/// progress. A stage can be marked done only in order.
enum AureaMakeSellFlow {
    static let stages: [String] = [
        "作るものを決める",
        "AIが下書きを作る",
        "内容を確認する",
        "価格を決める",
        "出品先を選ぶ（Market / Works）",
        "引き継ぐ（準備中）",
        "SNSで知らせる下書きを作る",
        "注文・返信・納品を進める",
    ]
    static func progress(doneCount: Int) -> String {
        let done = min(max(doneCount, 0), stages.count)
        return "\(done)/\(stages.count)段階"
    }
    static func percent(doneCount: Int) -> Int {
        let done = min(max(doneCount, 0), stages.count)
        return done * 100 / stages.count
    }
    /// Next stage index, or nil when all are done.
    static func nextStage(doneCount: Int) -> Int? {
        let done = min(max(doneCount, 0), stages.count)
        return done < stages.count ? done : nil
    }
    static func stageState(index: Int, doneCount: Int)
        -> String {
        if index < doneCount { return "済み" }
        if index == doneCount { return "いまここ" }
        return "これから"
    }
}

/// ④ 販売デスク: today's要点 only. Drafts are fixed
/// templates filled with the owner's own words; no
/// sales figures are invented.
enum AureaSalesDesk {
    static let todayHeading = "今日作るもの"
    static func todayLine(draftTitle: String?) -> String {
        if let draftTitle, !draftTitle.isEmpty {
            return "今日作るもの: \(draftTitle)"
        }
        return "今日作るもの: まだ決まっていません。"
            + "出品下書きから決められます。"
    }
    /// Price suggestion is a range around the owner's
    /// own price, never a promise of sales.
    static func priceSuggestion(ownPriceUSD: Double?)
        -> String {
        guard let price = ownPriceUSD,
              price.isFinite, price > 0 else {
            return "価格提案: あなたの希望価格を入れると、"
                + "前後の目安を表示します（準備中）"
        }
        let low = price * 0.8
        let high = price * 1.2
        return "価格提案: $\(AureaListingDraft.formatUSD(low))"
            + "〜$\(AureaListingDraft.formatUSD(high))"
            + "（目安です。売れる保証ではありません）"
    }
    static func snsDraft(title: String) -> String {
        let t = title.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !t.isEmpty else {
            return "SNS下書き: 出品下書きの題名を入れると"
                + "ここに下書きが出ます（投稿はしません）"
        }
        return "SNS下書き: 「\(t)」を作りました。"
            + "詳しくはプロフィールからどうぞ。"
            + "（下書きです。投稿はあなたが確認してから）"
    }
    static func replyDraft() -> String {
        "返信下書き: ありがとうございます。"
            + "内容を確認して、改めてご連絡します。"
            + "（下書きです。送信はあなたが確認してから）"
    }
    static func deliveryDraft(title: String) -> String {
        let t = title.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let name = t.isEmpty ? "ご注文の品" : "「\(t)」"
        return "納品文下書き: \(name)をお届けします。"
            + "内容をご確認ください。"
            + "（下書きです。送信はあなたが確認してから）"
    }
}

/// ⑤ エージェント専用決済: limit + approval + history,
/// on-device records only. Real payment is 準備中 and
/// never happens from here.
enum AureaAgentPay {
    static let preparingNote =
        "エージェント専用決済は準備中です。"
        + "ここでは上限と承認の記録だけを行い、"
        + "実際の支払いは行われません。"
    struct Entry: Codable, Equatable {
        var label: String
        var amountUSD: Double
        var approved: Bool
        var at: Double
        var line: String {
            "\(label): $\(AureaListingDraft.formatUSD(amountUSD))"
                + (approved
                    ? "（承認済み・実支払いなし）"
                    : "（承認待ち・実支払いなし）")
        }
    }
    static let maxHistory = 30
    /// A request is recordable only inside the owner's
    /// limit; over-limit requests are refused outright.
    static func canRequest(amountUSD: Double,
                           limitUSD: Double) -> Bool {
        amountUSD.isFinite && limitUSD.isFinite
            && amountUSD > 0 && limitUSD > 0
            && amountUSD <= limitUSD
    }
    static func requestBlockReason(amountUSD: Double,
                                   limitUSD: Double)
        -> String? {
        if !(limitUSD.isFinite && limitUSD > 0) {
            return "先に上限（USD）を設定してください。"
        }
        if !(amountUSD.isFinite && amountUSD > 0) {
            return "金額（USD）を正しく入れてください。"
        }
        if amountUSD > limitUSD {
            return "上限を超えるため受け付けません。"
        }
        return nil
    }
    static func appended(_ history: [Entry],
                         _ entry: Entry) -> [Entry] {
        Array(([entry] + history).prefix(maxHistory))
    }
    static func limitLine(limitUSD: Double?) -> String {
        guard let limitUSD, limitUSD.isFinite,
              limitUSD > 0 else {
            return "上限: 未設定"
        }
        return "上限: $\(AureaListingDraft.formatUSD(limitUSD))"
            + "まで（1回あたり）"
    }
}
