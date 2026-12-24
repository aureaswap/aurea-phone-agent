import AppIntents
import SwiftUI
import WidgetKit

/// すぐ話す widget (preparing, 2026-12-24): home screen
/// (small/medium/large) and lock screen (circular/
/// rectangular/inline). Tap opens aurea://talk, which lands
/// on the app's one existing mic entry. Numbers come only
/// from the App Group cache the app wrote after a real
/// fetch; no cache or stale cache shows guidance instead
/// of a number. Conversation bodies are never shown.
struct QuickTalkEntry: TimelineEntry {
    let date: Date
    let usedPct: Int?
    let resetLabel: String
    let balance: Double?

    var weeklyLine: String {
        guard let usedPct else {
            return "無料プラン：アプリを開くと表示"
        }
        if resetLabel.isEmpty {
            return "無料プラン　\(usedPct)%使用済み"
        }
        return "無料プラン　\(usedPct)%使用済み"
            + "（\(resetLabel)にリセット）"
    }

    var balanceLine: String {
        guard let balance else {
            return "追加のクレジット：アプリを開くと表示"
        }
        let text = balance == balance.rounded()
            ? String(Int(balance))
            : String(format: "%.2f", balance)
        return "追加のクレジット　残り\(text)クレジット"
            + "・有効期限なし"
    }

    static func load() -> QuickTalkEntry {
        let defaults = UserDefaults(
            suiteName: "group.gg.neighbor.advpilot")
        let updated = defaults?.double(
            forKey: "quickTalkUpdatedAt") ?? 0
        let fresh = updated > 0
            && Date().timeIntervalSince1970 - updated
                <= 24 * 60 * 60
        guard fresh, let defaults,
              defaults.object(forKey: "quickTalkUsedPct")
                  != nil else {
            return QuickTalkEntry(
                date: Date(), usedPct: nil,
                resetLabel: "", balance: nil)
        }
        return QuickTalkEntry(
            date: Date(),
            usedPct: defaults.integer(
                forKey: "quickTalkUsedPct"),
            resetLabel: defaults.string(
                forKey: "quickTalkResetLabel") ?? "",
            balance: defaults.object(
                forKey: "quickTalkBalance") == nil
                ? nil
                : defaults.double(forKey: "quickTalkBalance"))
    }
}

struct QuickTalkProvider: TimelineProvider {
    func placeholder(
        in context: Context) -> QuickTalkEntry {
        QuickTalkEntry(date: Date(), usedPct: nil,
                       resetLabel: "", balance: nil)
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (QuickTalkEntry) -> Void) {
        completion(QuickTalkEntry.load())
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<QuickTalkEntry>)
            -> Void) {
        let next = Calendar.current.date(
            byAdding: .minute, value: 30, to: Date())
            ?? Date().addingTimeInterval(1800)
        completion(Timeline(
            entries: [QuickTalkEntry.load()],
            policy: .after(next)))
    }
}

struct QuickTalkWidgetView: View {
    var entry: QuickTalkEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "mic.fill")
                    .font(.title3)
            }
            .widgetURL(URL(string: "aurea://talk"))
            .accessibilityLabel("AUREAと話す")
        case .accessoryInline:
            Label("AUREAと話す", systemImage: "mic.fill")
                .widgetURL(URL(string: "aurea://talk"))
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Label("すぐ話す", systemImage: "mic.fill")
                    .font(.headline)
                Text(entry.weeklyLine)
                    .font(.caption)
                    .lineLimit(2)
            }
            .widgetURL(URL(string: "aurea://talk"))
        default:
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: "mic.fill")
                        .foregroundStyle(
                            Color(red: 1.0, green: 0xD7 / 255,
                                  blue: 0x6A / 255))
                    Text("すぐ話す")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }
                Text("タップで音声会話（準備中）")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
                if family != .systemSmall {
                    Text(entry.weeklyLine)
                        .font(.subheadline.bold())
                        .foregroundStyle(
                            Color(red: 1.0, green: 0xD7 / 255,
                                  blue: 0x6A / 255))
                        .lineLimit(2)
                    Text(entry.balanceLine)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(2)
                }
                if family == .systemLarge {
                    if let used = entry.usedPct {
                        ProgressView(
                            value: Double(used), total: 100)
                            .tint(Color(
                                red: 1.0, green: 0xD7 / 255,
                                blue: 0x6A / 255))
                    }
                    Text("アップグレード（準備中）")
                        .font(.subheadline.bold())
                        .foregroundStyle(
                            Color(red: 0xB7 / 255,
                                  green: 0x8C / 255, blue: 1.0))
                }
            }
            .frame(maxWidth: .infinity,
                   maxHeight: .infinity,
                   alignment: .topLeading)
            .widgetURL(URL(string: "aurea://talk"))
        }
    }
}

struct QuickTalkWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: "AureaQuickTalk",
            provider: QuickTalkProvider()) { entry in
            QuickTalkWidgetView(entry: entry)
                .containerBackground(
                    Color(red: 0x0A / 255, green: 0x0F / 255,
                          blue: 0x1E / 255),
                    for: .widget)
        }
        .configurationDisplayName("AUREA すぐ話す")
        .description(
            "タップで音声会話。無料プランと追加のクレジットも表示します（準備中）。")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryCircular, .accessoryRectangular,
            .accessoryInline,
        ])
    }
}

/// Control Center / lock-screen control (iOS 18+): opens
/// aurea://talk, landing on the one existing mic entry.
/// The Action button itself can run the 「AUREAと話す」
/// shortcut; iOS does not let an app replace the side
/// button long-press directly.
struct QuickTalkControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: "AureaQuickTalkControl") {
            ControlWidgetButton(
                action: OpenURLIntent(
                    URL(string: "aurea://talk")!)) {
                Label("AUREAと話す", systemImage: "mic.fill")
            }
        }
        .displayName("AUREAと話す")
        .description("タップで音声会話を始めます（準備中）。")
    }
}
