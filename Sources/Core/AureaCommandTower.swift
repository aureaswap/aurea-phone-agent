// 司令塔 (preparing, 2026-12-26; real feed
// 2026-12-27): approvals, notifications, devices,
// talk-cashback, official apps and emergency stop
// in one view. Unread notifications and device-link
// state load for real (AureaRealAccountFeed); the
// agent approval queue is still preparing and
// nothing executes from this screen.
import Foundation

enum AureaCommandTower {
    struct Snapshot: Equatable {
        var waitingApprovals = 0
        // nil = not loaded yet; never shown as 0.
        var unreadNotifications: Int? = nil
        var devicesOnline = 0
    }

    static let sections: [(title: String, desc: String)] = [
        ("承認待ち",
         "1件ずつ許可／許可しない。決める前に実行されません。"),
        ("通知一覧（両方向）",
         "エージェントからとあなたからを1つの時系列に。"),
        ("端末の状態",
         "スマホ・PC・クラウドWindowsを1行で確認。"),
        ("話して貯まる",
         "学習キャッシュバック残高と今日の質問。"),
        ("公式アプリと更新",
         "公式・承認済みアプリだけ、更新確認付き。"),
        ("緊急停止",
         "固定ボタンで全部停止。再開しても自動で始まりません。"),
    ]

    /// 16-language title labels.
    static let titles: [String: String] = [
        "en": "Command tower", "ja": "司令塔",
        "zh-cn": "指挥塔", "zh-tw": "指揮塔",
        "ko": "사령탑", "es": "Torre de mando",
        "fr": "Tour de contrôle",
        "de": "Kommandozentrale",
        "pt": "Torre de comando",
        "ru": "Командный центр",
        "ar": "برج القيادة", "hi": "कमांड टावर",
        "id": "Menara komando",
        "vi": "Tháp điều khiển",
        "th": "หอบังคับการ", "tr": "Komuta kulesi",
    ]

    static func canAct(emergencyStopped: Bool) -> Bool {
        !emergencyStopped
    }

    static func summaryLine(_ s: Snapshot) -> String {
        "承認待ち \(s.waitingApprovals)件（準備中）・"
            + (s.unreadNotifications.map {
                "未読 \($0)件（実数）・"
            } ?? "未読は未確認・")
            + "接続中の端末 \(s.devicesOnline)台（実数）"
    }
}
