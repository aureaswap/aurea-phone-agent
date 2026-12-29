// AUREA Dive: shared frame -> on-device OCR elements ->
// numbered-pin guidance (準備中). iOS cannot tap other
// apps, so this never taps: it circles where the user
// themselves would tap, names the next choices, and
// stops at approval for send / pay / contract / delete /
// sign. Secret screens produce no pins and no labels;
// emergency stop blocks guidance entirely. Element
// labels stay on the phone (never logged or sent here);
// sending a frame remains the gated AureaScreenShareAI
// path. Logic mirrors operation_core.py ground() /
// classify() / authorize() for platform "iphone".
import Foundation

enum AureaScreenGuide {
    static let maxElements = 200
    static let maxPins = 8
    static let title = "番号ピンで案内する（送りません・準備中）"
    static let note =
        "共有中の画面をこの端末だけで読み取り、押せそうな"
        + "場所に番号を付けます。AIへは送りません。"
        + "タップはあなた自身がします。"
    static let secretLabel =
        "秘密の画面の可能性があるため、案内せず"
        + "フレームを消しました"
    static let emergencyLabel =
        "緊急停止中のため案内しません"
    static let notFoundLabel =
        "その場所はこの画面で見つかりませんでした。"
        + "画面を変えてからもう一度どうぞ"
    static let ambiguousLabel =
        "同じ名前が複数あるため、番号で選んでください"
    static let approvalLabel =
        "送信・支払い・契約・削除・署名に当たるため、"
        + "内容を自分で確認して、承認してから"
        + "あなた自身が押してください。声では承認できません"
    static let defaultChoices = [
        "次どこ押す？", "これは何？", "戻り方を教えて",
        "この画面を要約して",
    ]

    /// One OCR text element. Coordinates are normalized
    /// 0...1 with a top-left origin (the view converts
    /// Vision's bottom-left bounding boxes).
    struct Element: Equatable {
        var label: String
        var x: Double
        var y: Double
        var width: Double
        var height: Double
        var confidence: Double = 1

        var centerX: Double { x + width / 2 }
        var centerY: Double { y + height / 2 }
    }

    struct Pin: Equatable, Identifiable {
        var number: Int
        var element: Element
        var id: Int { number }
        var needsApproval: Bool {
            AureaScreenGuide.classify(element.label)
                == .approval
        }
    }

    enum Risk: Equatable {
        case safe
        case approval
        case blocked
    }

    enum Kind: Equatable {
        case pin
        case approvalNeeded
        case secretBlocked
        case emergencyBlocked
        case notFound
        case ambiguous
    }

    struct Guide: Equatable {
        var kind: Kind
        var pin: Pin?
        var message: String
        var choices: [String]
    }

    private static let secretWords = [
        "パスワード", "暗証番号", "認証コード", "秘密鍵",
        "password", "passcode", "otp", "private key",
        "seed phrase",
    ]
    private static let approvalWords = [
        "送信", "投稿", "購入", "支払", "決済", "注文",
        "削除", "署名", "契約", "公開", "送金", "振込",
        "send", "post", "buy", "pay", "checkout",
        "delete", "sign", "contract", "publish",
        "transfer",
    ]
    /// Words that usually mark a tappable control; used
    /// only to rank pin candidates, never to act.
    private static let actionWords = [
        "次へ", "戻る", "開く", "閉じる", "保存", "検索",
        "設定", "ログイン", "登録", "確認", "キャンセル",
        "ok", "next", "back", "open", "close", "save",
        "search", "settings", "login", "sign in",
    ]

    static func normalize(_ text: String) -> String {
        AureaScreenShareAI.foldingFullWidth(text)
            .lowercased()
            .filter { !$0.isWhitespace }
    }

    /// Gate lives in code, not in a prompt (mirrors
    /// operation_core.classify): credentials are the
    /// user's own hands, irreversible actions need the
    /// user's explicit in-app approval.
    static func classify(_ label: String) -> Risk {
        let text = normalize(label)
        if secretWords.contains(where: {
            text.contains(normalize($0))
        }) {
            return .blocked
        }
        if approvalWords.contains(where: {
            text.contains(normalize($0))
        }) {
            return .approval
        }
        return .safe
    }

    /// Bounded, de-duplicated element list: empty or
    /// off-screen boxes and secret-labelled elements are
    /// dropped before anything is shown.
    static func bounded(_ elements: [Element])
        -> [Element] {
        var out: [Element] = []
        for element in elements {
            let label = element.label.trimmingCharacters(
                in: .whitespacesAndNewlines)
            guard !label.isEmpty,
                  element.width > 0, element.height > 0,
                  element.centerX >= 0, element.centerX <= 1,
                  element.centerY >= 0, element.centerY <= 1,
                  classify(label) != .blocked else {
                continue
            }
            let kept = Element(
                label: label, x: element.x, y: element.y,
                width: element.width,
                height: element.height,
                confidence: element.confidence)
            let duplicate = out.contains {
                normalize($0.label) == normalize(label)
                    && abs($0.centerX - kept.centerX) < 0.03
                    && abs($0.centerY - kept.centerY) < 0.03
            }
            if !duplicate { out.append(kept) }
            if out.count >= maxElements { break }
        }
        return out
    }

    /// Numbered pins over the most control-like elements,
    /// reading order (top to bottom, left to right).
    static func pins(from elements: [Element]) -> [Pin] {
        let bounded = bounded(elements)
        func score(_ element: Element) -> Int {
            let text = normalize(element.label)
            var value = 0
            if actionWords.contains(where: {
                text.contains(normalize($0))
            }) { value += 2 }
            if classify(element.label) == .approval {
                value += 1
            }
            if element.label.count <= 12 { value += 1 }
            return value
        }
        let ranked = bounded.enumerated().sorted {
            let a = score($0.element), b = score($1.element)
            if a != b { return a > b }
            return $0.offset < $1.offset
        }
        let chosen = Array(ranked.prefix(maxPins))
            .map { $0.element }
            .sorted {
                if abs($0.centerY - $1.centerY) > 0.02 {
                    return $0.centerY < $1.centerY
                }
                return $0.centerX < $1.centerX
            }
        return chosen.enumerated().map {
            Pin(number: $0.offset + 1, element: $0.element)
        }
    }

    /// Find one target among pins. Exact first, then a
    /// unique partial match; ambiguity fails closed
    /// (mirrors operation_core.ground).
    static func ground(target: String, pins: [Pin])
        -> (pin: Pin?, ambiguous: Bool) {
        let want = normalize(target)
        guard !want.isEmpty else { return (nil, false) }
        let exact = pins.filter {
            normalize($0.element.label) == want
        }
        if exact.count == 1 { return (exact[0], false) }
        if exact.count > 1 { return (nil, true) }
        let partial = pins.filter {
            normalize($0.element.label).contains(want)
                || want.contains(normalize($0.element.label))
        }
        if partial.count == 1 { return (partial[0], false) }
        if partial.count > 1 { return (nil, true) }
        return (nil, false)
    }

    /// One guidance step. Never taps, never sends.
    static func guide(target: String, pins: [Pin],
                      secretScreen: Bool,
                      emergencyStopped: Bool) -> Guide {
        if emergencyStopped {
            return Guide(kind: .emergencyBlocked, pin: nil,
                         message: emergencyLabel,
                         choices: [])
        }
        if secretScreen {
            return Guide(kind: .secretBlocked, pin: nil,
                         message: secretLabel, choices: [])
        }
        let found = ground(target: target, pins: pins)
        if found.ambiguous {
            return Guide(kind: .ambiguous, pin: nil,
                         message: ambiguousLabel,
                         choices: pins.map {
                             "\($0.number)番「\($0.element.label)」"
                         })
        }
        guard let pin = found.pin else {
            return Guide(kind: .notFound, pin: nil,
                         message: notFoundLabel,
                         choices: defaultChoices)
        }
        if pin.needsApproval {
            return Guide(
                kind: .approvalNeeded, pin: pin,
                message: "\(pin.number)番「\(pin.element.label)」です。"
                    + approvalLabel,
                choices: ["内容を確認する", "やめる",
                          "戻り方を教えて"])
        }
        return Guide(
            kind: .pin, pin: pin,
            message: "\(pin.number)番「\(pin.element.label)」を"
                + "あなたが押してください。"
                + "押したら画面が変わるか見て、"
                + "次を案内します",
            choices: defaultChoices)
    }

    /// After an AI reply (existing gated send), circle
    /// the place it names: quoted labels in the reply are
    /// grounded against the on-device pins. No match
    /// means no circle is invented.
    static func highlight(reply: String, pins: [Pin])
        -> Pin? {
        var quoted: [String] = []
        var current = ""
        var inside = false
        for character in reply {
            if character == "「" {
                inside = true
                current = ""
            } else if character == "」", inside {
                inside = false
                if !current.isEmpty { quoted.append(current) }
            } else if inside {
                current.append(character)
            }
        }
        for label in quoted {
            let found = ground(target: label, pins: pins)
            if let pin = found.pin { return pin }
        }
        return nil
    }
}
