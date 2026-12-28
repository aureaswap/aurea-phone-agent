// 友達・メッセージ inside AUREA Dive, 準備中
// (2026-12-25). LINE-style friend add (QR / ID /
// invite link) and messaging with AI in between
// (translate, summarize, reply drafts, schedule
// adjustment, agent-to-agent coordination).
//
// Honest state: server wiring for real friends and
// real messages is NOT connected yet, so the friend
// list is empty (real count 0), nothing is sent,
// and the chat preview is labelled サンプル.
// No invented friends or messages. Sending always
// needs the user's confirmation; nothing sends
// during emergency stop. Block / report and
// stranger-contact limits are part of the design.
import Foundation

enum AureaFriends {
    static let title = "友達・メッセージ"
    static let preparing = "準備中"
    static let note =
        "友達追加とメッセージの入口です。"
        + "友達追加の申請は「ユーザーID・検索」の"
        + "完全一致検索から送れます。この画面の友達は"
        + "実データのみで、今は0人です。"
        + "メッセージ送信などの追加機能は準備中です。"
    static let sampleLabel =
        "サンプル表示（実メッセージではありません）"

    enum AddMethod: String, CaseIterable {
        case qr, id, invite
        var label: String {
            switch self {
            case .qr: return "QRコード"
            case .id: return "ID・電話番号・メールで探す"
            case .invite: return "招待リンク"
            }
        }
        var body: String {
            switch self {
            case .qr: return "相手のQRを読み取る／自分のQRを見せる"
            case .id: return "ID・電話番号・Museメール・AUREAエージェントメール・自分のドメインのメールで完全一致検索して申請する"
            case .invite: return "リンクを送って友達になってもらう"
            }
        }
    }

    /// AIが間に入る手伝い。送信は本人の確認後。
    static let aiAssist: [(String, String)] = [
        ("翻訳", "相手の言葉をその場で翻訳して表示"),
        ("要約", "長いやり取りを短くまとめる"),
        ("返信案", "返信の下書きを作り、確認してから送る"),
        ("予定の調整", "候補日を出して予定を合わせる"),
        ("相手のAIと調整",
         "予定合わせや予約をAI同士で済ませ、結果だけ受け取る"),
    ]

    static let safety: [(String, String)] = [
        ("ブロック・通報", "いつでもブロックでき、通報もできる"),
        ("知らない人からの連絡制限",
         "友達以外からの連絡は既定で制限"),
        ("個人情報の自動伏せ字",
         "電話番号・住所らしい内容は送る前に伏せる"),
        ("緊急停止", "緊急停止中は送信しない"),
    ]

    struct Plus: Equatable {
        let id: String
        let title: String
        let body: String
    }

    /// 追加10件（全部準備中、承認必須）。
    static let plus: [Plus] = [
        Plus(id: "agent_coord", title: "相手のAIと調整",
             body: "予定合わせや予約をAI同士で済ませて、結果だけ受け取ります。"),
        Plus(id: "family_watch", title: "家族の見守り",
             body: "離れた家族の様子を、同意の上でゆるく知らせます。健康連動は入れません。"),
        Plus(id: "voice_clone", title: "自分の声の分身",
             body: "本人の声で電話や読み上げ。同意と明示つきで、他人の声の無断利用は禁止です。"),
        Plus(id: "memory_lend", title: "記憶の貸し出し",
             body: "自分のAIの知識や作業手順を他の人に貸して、還元を受けます。"),
        Plus(id: "offline_emergency", title: "オフライン緊急AI",
             body: "ネットが切れても、連絡先・避難・翻訳が端末で動きます。"),
        Plus(id: "shopping_agent", title: "買い物の代理",
             body: "条件を伝えたら探して比べ、買う直前で確認します。支払いは承認必須です。"),
        Plus(id: "documents_agent", title: "書類の代理",
             body: "役所や契約の書類を読み、記入案と期限を出します。提出は本人が確認します。"),
        Plus(id: "memories", title: "思い出の整理",
             body: "写真と会話から、家族向けの記録を自動で作ります。"),
        Plus(id: "work_double", title: "仕事の分身",
             body: "不在中にメールと電話を受け、要約と返信案を残します。送信は確認後です。"),
        Plus(id: "room_3d", title: "3Dの部屋で集まる",
             body: "友達のエージェントが部屋に来て、一緒に作業します。"),
    ]

    static func plusItem(_ id: String) -> Plus? {
        plus.first { $0.id == id }
    }

    /// Mask phone / postal / address-like personal data.
    static func maskPersonal(_ text: String) -> String {
        var out = text
        let rules: [(String, String)] = [
            (#"0\d{1,4}[- ]?\d{1,4}[- ]?\d{4}"#, "•••-•••-••••"),
            (#"〒?\d{3}-\d{4}"#, "〒•••-••••"),
            (#"[\w.+-]+@[\w-]+\.[\w.]+"#, "•••@•••"),
        ]
        for (pattern, replacement) in rules {
            out = out.replacingOccurrences(
                of: pattern, with: replacement,
                options: .regularExpression)
        }
        return out
    }

    enum SendGate: Equatable {
        case blockedEmergencyStop
        case blockedNotFriend
        case blockedNoConfirm
        case readyPreparing
    }

    /// Send gate: even when all conditions hold the
    /// result is only .readyPreparing — real sending
    /// stays disabled until wiring + device E2E.
    static func sendGate(
        isFriend: Bool, confirmed: Bool,
        emergencyStopped: Bool
    ) -> SendGate {
        if emergencyStopped { return .blockedEmergencyStop }
        if !isFriend { return .blockedNotFriend }
        if !confirmed { return .blockedNoConfirm }
        return .readyPreparing
    }

    static func gateNotice(_ gate: SendGate) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。送信しません。"
        case .blockedNotFriend:
            return "友達以外へは送れません（知らない人からの連絡制限）。"
        case .blockedNoConfirm:
            return "送信前に内容の確認が必要です。"
        case .readyPreparing:
            return "確認できました。実配線が終わるまで送信はしません（準備中）。"
        }
    }

    /// Sample bubbles, always labelled as sample.
    static let sampleChat: [(mine: Bool, text: String)] = [
        (false, "明日の予定、どうする？"),
        (true, "午前中なら大丈夫だよ"),
        (false, "じゃあ10時にしよう。場所はAIに調整してもらうね"),
        (false, "これ見て https://aureaswap.com/ai （サンプルリンク）"),
    ]
}
