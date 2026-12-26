// Special login flow (2026-12-25, user approved):
// wallet-signature and similar logins that only the
// user's own wallet can complete. Mirrors Android
// SpecialLogin so both clients share one vocabulary.
//
// Flow: detect login screen -> ask
// 「ウォレットでログインしますか？」-> on approval open
// the wallet app and guide to the signing screen ->
// only the user presses sign -> return to the
// original screen and resume.
//
// Hard rules: passwords / private keys / seed
// phrases are never accepted, stored or echoed.
// Asset-moving or permission-granting signatures
// (transfer / approve / permit / swap / bridge /
// mint / burn / setApprovalForAll) stop with a
// warning, never treated as a login. Emergency stop
// blocks every step. 準備中 until real-device E2E.
import Foundation

enum AureaSpecialLogin {
    static let title = "特殊なログイン（ウォレット署名）"
    static let askText = "ウォレットでログインしますか？"
    static let askSub =
        "許可するとウォレットを開いて署名画面まで案内します。"
        + "署名はあなたが押してください。"
        + "パスワードや秘密鍵は受け取りません。"
    static let signGuideText =
        "ウォレットの署名画面を開きました。"
        + "内容を確認して、署名だけあなたが押してください。"
    static let resumeText =
        "ログインが終わりました。元の画面に戻って続きをやります。"
    static let deniedText = "ログインをやめました。元の画面のままです。"
    static let dangerText =
        "止めました。これはログインではなく、送金や許可の署名の"
        + "可能性があります。内容をよく確認してください。"
        + "心当たりがなければ署名しないでください。"
    static let secretRefusedText =
        "パスワード・秘密鍵・シードフレーズは受け取りません。"
        + "入力しないでください。署名はウォレットの中でだけ行います。"
    static let estopText = "緊急停止中です。ログイン案内はしません。"
    static let preparingText = "実機での確認が終わるまで準備中です。"

    enum Kind: Equatable {
        case none
        case walletLogin
        case walletSignMessage
        case dangerAssetOrPermission
        case passwordEntry
        case passkeyOrOtp
    }

    enum Step: Equatable {
        case idle
        case detected
        case askUser
        case openWallet
        case waitingUserSign
        case returnedResume
        case done
        case denied
        case blockedDanger
        case blockedEmergencyStop
        case blockedSecret
    }

    // Any danger hit wins over login vocabulary.
    static let dangerWords = [
        "approve", "allowance", "permit", "transfer",
        "send", "swap", "bridge", "mint", "burn",
        "setapprovalforall", "increaseallowance",
        "送金", "出金", "承認して許可", "利用許可",
        "トークンの許可", "支出上限",
    ]
    static let loginWords = [
        "connect wallet", "connect your wallet",
        "wallet login", "sign in with wallet",
        "sign-in with ethereum", "siwe",
        "ウォレットでログイン", "ウォレット接続",
        "ウォレットを接続",
    ]
    static let signWords = [
        "sign message", "signature request",
        "personal_sign", "eth_signtypeddata",
        "署名してください", "署名リクエスト",
        "メッセージに署名",
    ]
    static let passwordWords = [
        "password", "パスワードを入力", "パスワード入力",
    ]
    static let passkeyWords = [
        "passkey", "パスキー", "認証コード",
        "確認コード", "one-time code",
    ]

    static func detect(_ screenText: String) -> Kind {
        let t = screenText.lowercased()
        if t.trimmingCharacters(in: .whitespacesAndNewlines)
            .isEmpty { return .none }
        let hasWallet = t.contains("wallet")
            || t.contains("ウォレット")
            || t.contains("metamask")
            || t.contains("trust wallet")
            || t.contains("phantom")
        if dangerWords.contains(where: { t.contains($0) })
            && (hasWallet || t.contains("署名")
                || t.contains("sign")) {
            return .dangerAssetOrPermission
        }
        if loginWords.contains(where: { t.contains($0) }) {
            return .walletLogin
        }
        if signWords.contains(where: { t.contains($0) }) {
            return .walletSignMessage
        }
        if passkeyWords.contains(where: { t.contains($0) }) {
            return .passkeyOrOtp
        }
        if passwordWords.contains(where: { t.contains($0) }) {
            return .passwordEntry
        }
        return .none
    }

    static func looksLikeSecret(_ input: String) -> Bool {
        let t = input.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if t.isEmpty { return false }
        // 0x + 64 hex = private key shape
        if t.count == 66, t.lowercased().hasPrefix("0x"),
           t.dropFirst(2).allSatisfy({ $0.isHexDigit }) {
            return true
        }
        // 12/18/24 lowercase words = seed phrase shape
        let words = t.lowercased()
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        if [12, 18, 24].contains(words.count),
           words.allSatisfy({ w in
               (3...8).contains(w.count)
                   && w.allSatisfy { $0.isLetter && $0.isLowercase }
           }) {
            return true
        }
        let lower = t.lowercased()
        return ["password=", "password:", "private_key",
                "秘密鍵", "シードフレーズ"]
            .contains { lower.contains($0) }
    }

    struct Decision: Equatable {
        let step: Step
        let message: String
        var openWalletUrl: String? = nil
        var resumeOriginalTask: Bool = false
    }

    // Known wallet entry points (no secret in URL).
    static let walletLinks: [(String, String)] = [
        ("MetaMask", "metamask://"),
        ("Trust Wallet", "trust://"),
        ("Phantom", "phantom://"),
        ("Coinbase Wallet", "cbwallet://"),
    ]

    static func walletLink(_ name: String?) -> String {
        walletLinks.first {
            $0.0.caseInsensitiveCompare(name ?? "")
                == .orderedSame
        }?.1 ?? walletLinks[0].1
    }

    static func next(
        step: Step,
        kind: Kind,
        userApproved: Bool? = nil,
        signCompleted: Bool = false,
        emergencyStopped: Bool = false,
        walletName: String? = nil
    ) -> Decision {
        if emergencyStopped {
            return Decision(step: .blockedEmergencyStop,
                            message: estopText)
        }
        if kind == .dangerAssetOrPermission {
            return Decision(step: .blockedDanger,
                            message: dangerText)
        }
        switch step {
        case .idle, .detected:
            switch kind {
            case .walletLogin, .walletSignMessage:
                return Decision(step: .askUser,
                                message: askText + askSub)
            case .passwordEntry, .passkeyOrOtp:
                return Decision(
                    step: .askUser,
                    message: "ログイン画面です。入力はあなたが"
                        + "行ってください。"
                        + "パスワードや認証コードは"
                        + "受け取りません。")
            default:
                return Decision(step: .idle, message: "")
            }
        case .askUser:
            switch userApproved {
            case .some(true):
                return Decision(
                    step: .openWallet,
                    message: signGuideText,
                    openWalletUrl: walletLink(walletName))
            case .some(false):
                return Decision(step: .denied,
                                message: deniedText)
            case .none:
                return Decision(step: .askUser,
                                message: askText + askSub)
            }
        case .openWallet:
            return Decision(step: .waitingUserSign,
                            message: signGuideText)
        case .waitingUserSign:
            if signCompleted {
                return Decision(step: .returnedResume,
                                message: resumeText,
                                resumeOriginalTask: true)
            }
            return Decision(step: .waitingUserSign,
                            message: signGuideText)
        case .returnedResume:
            return Decision(step: .done, message: resumeText)
        default:
            return Decision(step: step, message: "")
        }
    }

    static func guardInput(_ input: String) -> Decision? {
        looksLikeSecret(input)
            ? Decision(step: .blockedSecret,
                       message: secretRefusedText)
            : nil
    }
}
