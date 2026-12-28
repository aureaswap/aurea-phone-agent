// Everyday useful tools sheet (2026-12-26 night):
// scam-sign check, shopping-list total, schedule
// text and a local emergency card. Everything runs
// on this iPhone only: links are never opened,
// nothing is sent, and the emergency card text is
// stored only in this app's defaults on device.
#if !LAB_PAD
import SwiftUI

struct AureaUsefulToolsView: View {
    var close: () -> Void
    @State private var message = ""
    @State private var checked: [String]? = nil
    @State private var listText = ""
    @State private var scheduleText = ""
    @State private var emergencyCard = ""

    private var listItems: [AureaUsefulTools.ListItem] {
        AureaUsefulTools.parseList(listText)
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Text("毎日の便利ツール")
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                    Button("閉じる") { close() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                        .frame(minWidth: 44, minHeight: 44)
                        .accessibilityIdentifier(
                            "useful-tools-close")
                }
                Text("すべてこのiPhoneの中だけで動きます。"
                    + "リンクは開かず、外へ送信しません。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)

                section("怪しいメッセージの確認")
                TextEditor(text: $message)
                    .frame(minHeight: 72)
                    .font(.body)
                    .accessibilityIdentifier(
                        "useful-tools-message")
                Button("確認する") {
                    checked = AureaUsefulTools
                        .scamWarningSigns(message)
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier(
                    "useful-tools-check")
                if let checked {
                    if checked.isEmpty {
                        Text("目立つ警告サインは"
                            + "見つかりませんでした。"
                            + "安全の保証ではありません。")
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink)
                    } else {
                        ForEach(checked, id: \.self) { sign in
                            Text("・" + sign)
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink)
                        }
                    }
                }

                section("買い物リスト（1行に 名前 金額）")
                TextEditor(text: $listText)
                    .frame(minHeight: 72)
                    .font(.body)
                    .accessibilityIdentifier(
                        "useful-tools-list")
                Text("残りの合計: "
                    + "\(AureaUsefulTools.remainingTotal(listItems))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)

                section("日程候補（1行に1つ）")
                TextEditor(text: $scheduleText)
                    .frame(minHeight: 72)
                    .font(.body)
                    .accessibilityIdentifier(
                        "useful-tools-schedule")
                let numbered = AureaUsefulTools.scheduleText(
                    scheduleText.components(
                        separatedBy: .newlines))
                if !numbered.isEmpty {
                    Text(numbered)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                        .textSelection(.enabled)
                }

                section("緊急カード（このiPhoneの中だけ）")
                TextEditor(text: $emergencyCard)
                    .frame(minHeight: 72)
                    .font(.body)
                    .accessibilityIdentifier(
                        "useful-tools-emergency")
                Button("このiPhoneに保存する") {
                    UserDefaults.standard.set(
                        AureaUsefulTools
                            .cleanedEmergencyCard(
                                emergencyCard),
                        forKey: AureaUsefulTools
                            .emergencyCardKey)
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier(
                    "useful-tools-save")
            }
            .padding(16)
        }
        .background(Theme.paper.ignoresSafeArea())
        .accessibilityIdentifier("useful-tools-sheet")
        .onAppear {
            emergencyCard = UserDefaults.standard
                .string(forKey: AureaUsefulTools
                    .emergencyCardKey) ?? ""
        }
    }

    private func section(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(Theme.ink)
            .padding(.top, 6)
    }
}
#endif
