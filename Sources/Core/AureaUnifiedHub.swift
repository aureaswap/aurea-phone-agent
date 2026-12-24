// AUREA Dive build 101: unified hub -- mail, phone,
// friend chat, AI reply drafts and research on one
// in-app screen, wired to the surfaces that already
// exist (agent mail, agent-network shared space, the
// on-device draft inbox, the chat composer). Pure
// logic only. Anything not connected stays 準備中:
// the phone number is a paid-plan extra (never a free
// number) and no call, send or booking is executed
// from the hub. Original AUREA wording throughout.
import Foundation

enum AureaUnifiedHub {
    static let menuLabel = "全部入りハブ"
    static let title = "全部入りハブ"
    static let lead =
        "メールも電話も友達とのチャットもAI返信も"
        + "リサーチも、このアプリの中でまとめて"
        + "使えます。"
    static let note =
        "「準備中」と書かれたものは、まだつながって"
        + "いないか確認中です。送信・電話・予約は"
        + "承認なしに実行されません。"

    enum Channel: String, CaseIterable, Equatable {
        case mail, phone, friend, aiDraft, research

        var heading: String {
            switch self {
            case .mail: return "メール"
            case .phone: return "電話"
            case .friend: return "友達チャット"
            case .aiDraft: return "AI返信下書き"
            case .research: return "リサーチ"
            }
        }

        var icon: String {
            switch self {
            case .mail: return "envelope.fill"
            case .phone: return "phone.fill"
            case .friend: return "person.2.fill"
            case .aiDraft: return "text.bubble.fill"
            case .research: return "magnifyingglass"
            }
        }

        /// Pill text shown on every card. Phone is the
        /// only fully preparing channel; AI drafts work
        /// on device while sending stays preparing.
        var pill: String {
            switch self {
            case .mail, .friend, .research:
                return "利用可能"
            case .phone:
                return "準備中"
            case .aiDraft:
                return "下書き利用可能・承認後は自分のアプリで送信"
            }
        }

        var isPreparing: Bool { self == .phone }

        var detail: String {
            switch self {
            case .mail:
                return "エージェント専用メール"
                    + "（名前@aureamail.com）で送受信"
                    + "できます。受信箱をアプリ内で読む"
                    + "画面は準備中です。"
            case .phone:
                return "日本の050番号で、AIが電話を"
                    + "かけたり受けたりする形を準備中"
                    + "です。専用番号は有料プランの"
                    + "特典（オプション）で、無料番号"
                    + "ではありません。まだ電話は"
                    + "かけられません。"
            case .friend:
                return "共同共有でつながった相手の"
                    + "AUREAと、承認制で提案を"
                    + "やり取りできます。招待コードで"
                    + "接続します。"
            case .aiDraft:
                return "相手の文面を貼ると、返信の"
                    + "下書きを作って下書き受け皿に"
                    + "入れます。承認後は自分のアプリで"
                    + "送信でき、勝手には送られません。"
            case .research:
                return "調べたいことを入れると、"
                    + "チャット欄にリサーチの指示を"
                    + "入れます。送信を押すと調べ"
                    + "始めます。"
            }
        }

        var buttonLabel: String {
            switch self {
            case .mail: return "メールアドレスを見る"
            case .phone: return "有料プランを見る（準備中）"
            case .friend: return "友達とつながる"
            case .aiDraft: return "返信の下書きを作る"
            case .research: return "チャット欄に入れる"
            }
        }
    }

    static let channels: [Channel] = Channel.allCases

    /// Mail line for the hub card, from the real mail
    /// state only. No address is ever fabricated.
    static func mailLine(
        _ state: AureaAccountLogic.MailState?
    ) -> String {
        switch state {
        case .issued(let address):
            return "あなたのアドレス: \(address)"
        case .notIssued:
            return "アドレスはまだ未発行です。"
                + "名前を予約すると発行されます。"
        case .signInRequired:
            return "サインインすると、あなたの"
                + "アドレスを表示します。"
        case .preparing:
            return "エージェントメールは準備中です。"
        case nil:
            return "アドレスを確認中です。"
        }
    }

    static let maxDraftInput = 300
    static let maxResearchInput = 200

    /// Why an AI reply draft cannot be made, or nil
    /// when it can. Secrets never leave the phone:
    /// the same guard as the draft inbox applies
    /// before anything is sent to aureaswap.com.
    static func draftBlockReason(
        text: String, emergencyStopped: Bool
    ) -> String? {
        if emergencyStopped {
            return "緊急停止中は下書きを作れません。"
                + "解除はメイン画面のバーから。"
        }
        let clean = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if clean.isEmpty {
            return "相手の文面を入れてください"
                + "（秘密情報は入れない）。"
        }
        if clean.count > maxDraftInput {
            return "文面は\(maxDraftInput)文字以内に"
                + "してください。"
        }
        if AureaDraftInbox.looksSecret(clean) {
            return "秘密らしい文字が含まれているため"
                + "送りません。伏せてから入れて"
                + "ください。"
        }
        return nil
    }

    /// Prompt for the existing chat path. Asks for the
    /// reply text only, so the draft can be saved
    /// as-is into the draft inbox.
    static func draftPrompt(text: String) -> String {
        let clean = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        return "次の文面への返信の下書きを、日本語で"
            + "丁寧に1つだけ書いてください。返信文"
            + "だけを出し、説明や前置きは付けないで"
            + "ください。\n---\n\(clean)"
    }

    /// Clean a generated draft: trim, drop a leading
    /// label line, cap at the inbox limit. Nil when
    /// nothing usable came back.
    static func cleanedDraft(_ raw: String?) -> String? {
        guard var text = raw?.trimmingCharacters(
            in: .whitespacesAndNewlines),
            !text.isEmpty else { return nil }
        for label in ["返信の下書き:", "返信の下書き：",
                      "下書き:", "下書き："] {
            if text.hasPrefix(label) {
                text = String(text.dropFirst(label.count))
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines)
            }
        }
        if text.isEmpty { return nil }
        return String(text.prefix(2000))
    }

    /// Composer text for a research request. Nil when
    /// the topic is empty, too long, or secret-like.
    static func researchComposerText(
        topic: String
    ) -> String? {
        let clean = topic.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !clean.isEmpty,
              clean.count <= maxResearchInput,
              !AureaDraftInbox.looksSecret(clean)
        else { return nil }
        return "/swarm 次のテーマをリサーチして、"
            + "要点と根拠をまとめてください: \(clean)"
    }
}
