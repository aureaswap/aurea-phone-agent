// AUREA Dive visible operation (2026-12-25, preparing).
// User proposal: let the phone agent operate the screen
// with a visible mouse cursor and typing, the way a person
// would. On iOS an app cannot do that to another app:
// there is no public API to tap, type, or draw over another
// app, and no overlay window above other apps. What this
// app can honestly show is its own operation stage inside
// AUREA Dive itself: the cursor gliding to the target, the
// tap ripple, and the text being typed, mirroring the real
// step the engine is executing through the external board
// (Bluetooth HID mouse/keyboard + AssistiveTouch) while the
// user watches the other app. The stage never invents a
// step: it renders only the action the engine publishes.
// Pure logic only: no UI/device frameworks, unit-testable.
import Foundation

/// How visibly the in-app stage plays each step.
/// `visible` is the default: slow enough to follow.
/// `fast` keeps the caption and a short glide for people
/// who only want the result. The choice changes only the
/// in-app stage; the board's real tap/type speed and every
/// safety gate are untouched.
enum AureaOperationSpeed: String, CaseIterable, Equatable {
    case visible
    case fast

    static let defaultsKey = "aurea.operationSpeed"
    static let `default`: AureaOperationSpeed = .visible

    static func normalize(_ raw: String?) -> AureaOperationSpeed {
        AureaOperationSpeed(rawValue: raw ?? "") ?? .default
    }

    var label: String {
        switch self {
        case .visible: return "見える操作"
        case .fast: return "速い操作"
        }
    }

    var detail: String {
        switch self {
        case .visible:
            return "カーソルの移動・タップ・文字入力を、目で追える速さで見せます"
        case .fast:
            return "短い表示だけにして、結果を早く見せます"
        }
    }

    /// Cursor glide across the stage, milliseconds.
    var cursorMoveMs: Int {
        switch self {
        case .visible: return 650
        case .fast: return 160
        }
    }

    /// Tap ripple lifetime, milliseconds.
    var rippleMs: Int {
        switch self {
        case .visible: return 700
        case .fast: return 220
        }
    }

    /// One typed character appearing, milliseconds.
    /// Japanese text is revealed per character so the
    /// owner can read along; fast mode still reveals
    /// instead of pasting the whole line at once.
    var typeCharMs: Int {
        switch self {
        case .visible: return 90
        case .fast: return 18
        }
    }

    /// Pause on the finished step before the next one
    /// replaces it, milliseconds.
    var holdMs: Int {
        switch self {
        case .visible: return 500
        case .fast: return 120
        }
    }
}

/// One real engine step, as shown on the in-app stage.
/// `x`/`y` are the target centre as a fraction of the
/// shared screen (0...1), when the step has a place.
/// Labels and typed text are secret-redacted and capped
/// before they ever reach the stage.
struct AureaVisibleAction: Equatable {
    enum Kind: String, Equatable {
        case look      // reading the shared screen
        case tap
        case type
        case swipe
        case open      // opening an app by name
        case home
        case back
        case approval  // waiting for the owner's decision
        case stopped   // emergency stop / user stop
    }

    let kind: Kind
    let label: String
    let text: String
    let x: Double?
    let y: Double?
    /// Monotonic step number within the run, so the stage
    /// can tell a repeated identical action from a stale one.
    let step: Int

    static let labelCap = 24
    static let textCap = 60

    init(kind: Kind, label: String = "", text: String = "",
         x: Double? = nil, y: Double? = nil, step: Int = 0) {
        self.kind = kind
        self.label = Self.capped(label, cap: Self.labelCap)
        self.text = Self.capped(text, cap: Self.textCap)
        self.x = Self.fraction(x)
        self.y = Self.fraction(y)
        self.step = step
    }

    /// Engine kind strings ("tap", "type", ...) mapped to
    /// stage kinds; an unknown kind shows nothing rather
    /// than a made-up action.
    static func kind(forEngineKind raw: String) -> Kind? {
        switch raw {
        case "tap": return .tap
        case "type": return .type
        case "swipe": return .swipe
        case "open": return .open
        case "home": return .home
        case "back": return .back
        default: return nil
        }
    }

    /// Target fraction from screen points; a missing or
    /// out-of-range coordinate becomes nil (stage centre),
    /// never a cursor pinned to a corner by bad data.
    static func fraction(points: Int, extent: Double) -> Double? {
        guard points > 0, extent > 0, extent.isFinite
        else { return nil }
        return fraction(Double(points) / extent)
    }

    private static func fraction(_ value: Double?) -> Double? {
        guard let value, value.isFinite,
              value > 0, value < 1 else { return nil }
        return value
    }

    private static func capped(_ raw: String, cap: Int) -> String {
        let oneLine = AureaSecretRedactor.redact(raw)
            .components(separatedBy: .newlines)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        guard oneLine.count > cap else { return oneLine }
        return String(oneLine.prefix(cap)) + "…"
    }

    /// Short "what AUREA is doing now" line for the stage.
    var caption: String {
        switch kind {
        case .look:
            return "画面を見ています"
        case .tap:
            return label.isEmpty
                ? "タップしています"
                : "「\(label)」をタップしています"
        case .type:
            return label.isEmpty
                ? "文字を打っています"
                : "「\(label)」に文字を打っています"
        case .swipe:
            return "画面をスクロールしています"
        case .open:
            return label.isEmpty
                ? "アプリを開いています"
                : "「\(label)」を開いています"
        case .home:
            return "ホーム画面に戻っています"
        case .back:
            return "前の画面に戻っています"
        case .approval:
            return label.isEmpty
                ? "あなたの承認を待っています"
                : "「\(label)」の承認を待っています"
        case .stopped:
            return "止めました"
        }
    }

    /// Where the cursor rests for this step, as stage
    /// fractions. Steps without a place use the centre;
    /// swipe ends offset toward its direction is the
    /// view's job, the resting point stays central.
    var cursorX: Double { x ?? 0.5 }
    var cursorY: Double { y ?? 0.5 }

    var showsRipple: Bool { kind == .tap }
    var showsTyping: Bool { kind == .type && !text.isEmpty }
}

enum AureaVisibleOperation {
    static let title = "見える操作"
    static let preparingLabel = "準備中"

    /// The stage is an in-app mirror, and says so: the
    /// real tap/type happens in the other app through
    /// the board, not on this card.
    static let stageNote =
        "この表示はAUREA Diveの中の操作ミラーです。"
        + "実際のタップと文字入力は、外部基板が"
        + "Bluetoothマウス・キーボードとして行います。"

    /// Why the app alone cannot operate other apps, in
    /// owner-facing words. Kept in Core so the settings
    /// copy and the tests share one honest text.
    static let iosLimitNote =
        "iPhoneの仕様で、アプリが他のアプリの画面に"
        + "カーソルを出したり、自動でタップ・文字入力"
        + "したりすることはできません（公開APIがなく、"
        + "他のアプリの上に重ねて表示もできません）。"
        + "他のアプリを操作する経路は、外部基板を"
        + "Bluetoothマウス・キーボードとしてつなぎ、"
        + "AssistiveTouchをONにしてポインタを動かす形"
        + "だけです。画面の中身は、同意した画面共有で"
        + "読み取ります。基板だけでは画面は見えません。"

    static let settingsHeader = "見える操作（準備中）"
    static let settingsFooter =
        "操作の様子（カーソル移動・タップ・文字入力）を"
        + "このアプリの中で見える形にします。速さは"
        + "表示だけの切り替えで、承認・緊急停止・"
        + "パスワード入力の禁止は変わりません。"
        + iosLimitNote

    /// The stage shows only while a real run is active
    /// (or holding its last step); emergency stop swaps
    /// it to the stopped caption instead of animating on.
    static func shouldShow(action: AureaVisibleAction?,
                           running: Bool,
                           emergencyStopped: Bool) -> Bool {
        guard action != nil else { return false }
        if emergencyStopped {
            return action?.kind == .stopped
        }
        return running || action?.kind == .approval
            || action?.kind == .stopped
    }

    /// Characters of `text` revealed after `elapsedMs`
    /// at this speed: 0 at the start, all of it once the
    /// per-character time has covered the whole line.
    static func revealedCount(text: String, elapsedMs: Int,
                              speed: AureaOperationSpeed) -> Int {
        guard elapsedMs > 0, !text.isEmpty else { return 0 }
        let perChar = max(1, speed.typeCharMs)
        return min(text.count, elapsedMs / perChar)
    }

    static func revealedText(_ text: String, elapsedMs: Int,
                             speed: AureaOperationSpeed) -> String {
        String(text.prefix(
            revealedCount(text: text, elapsedMs: elapsedMs,
                          speed: speed)))
    }

    /// Eased cursor position between two stage points.
    /// `progress` is clamped; the curve is ease-in-out so
    /// the glide starts and lands gently, like a hand.
    static func cursorPoint(fromX: Double, fromY: Double,
                            toX: Double, toY: Double,
                            progress: Double) -> (x: Double, y: Double) {
        let t = min(1, max(0, progress.isFinite ? progress : 0))
        let eased = t * t * (3 - 2 * t)
        return (fromX + (toX - fromX) * eased,
                fromY + (toY - fromY) * eased)
    }

    /// Ripple scale/opacity over its lifetime: grows and
    /// fades, gone at both ends of the window.
    static func ripple(progress: Double)
        -> (scale: Double, opacity: Double) {
        let t = min(1, max(0, progress.isFinite ? progress : 0))
        return (0.35 + 0.85 * t, (1 - t) * 0.85)
    }
}
