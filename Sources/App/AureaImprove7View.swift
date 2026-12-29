// スマホAI改善4件の入口 (2026-12-27, 準備中):
// 覚えた手順の登録・一覧・実行、先回り提案の
// ON/OFFと頻度、声の割り込み・相づち、オフライン
// メモ・リマインダー。実行は既存エンジンへ渡し、
// 承認ゲートと緊急停止はそのまま効く。
#if !LAB_PAD
import SwiftUI

struct AureaImprove7View: View {
    var close: () -> Void
    /// Runs a remembered recipe through the normal
    /// chat/operation path in the home view.
    var runGoal: (String) -> Void

    @State private var userRecipes:
        [AureaImprove7.Recipe] =
        AureaImprove7.loadUserRecipes()
    @State private var appName = ""
    @State private var trigger = ""
    @State private var stepsText = ""
    @State private var shareOptIn = false
    @State private var recipeNotice = ""

    @State private var suggestEnabled =
        UserDefaults.standard.object(
            forKey: "aurea.improve7.suggestEnabled")
            as? Bool ?? true
    @State private var locationConsent =
        UserDefaults.standard.bool(
            forKey: "aurea.improve7.locationConsent")
    @State private var suggestPreview = ""

    @State private var bargeInEnabled =
        UserDefaults.standard.object(
            forKey: "aurea.improve7.bargeIn")
            as? Bool ?? true
    @State private var voiceTest = ""
    @State private var voiceNotice = ""

    @State private var offlineItems:
        [AureaImprove7.OfflineItem] =
        AureaImprove7.loadOfflineItems()
    @State private var memoText = ""
    @State private var offlineNotice = ""

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Text(AureaImprove7.menuTitle)
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                    Button("閉じる") { close() }
                        .font(.subheadline
                            .weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                        .frame(minWidth: 44,
                               minHeight: 44)
                        .accessibilityIdentifier(
                            "improve7-close")
                }
                Text("実機確認が済むまで準備中です。"
                    + "購入・送信・削除等は承認カードで"
                    + "止まり、緊急停止はいつでも有効です。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)

                section("アプリの手順を覚える")
                Text("一度教えた手順を覚えて、次から"
                    + "一言で再現します。共有は任意で、"
                    + "個人情報は含めません。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                ForEach(AureaImprove7.templates
                        + userRecipes) { recipe in
                    recipeRow(recipe)
                }
                TextField("アプリ名（例: ロピア）",
                          text: $appName)
                    .textFieldStyle(.roundedBorder)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-app-name")
                TextField("一言の合言葉（例: ロピアでいつもの）",
                          text: $trigger)
                    .textFieldStyle(.roundedBorder)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-trigger")
                TextEditor(text: $stepsText)
                    .frame(minHeight: 88)
                    .accessibilityIdentifier(
                        "improve7-steps")
                Text("手順は1行に1つ。パスワード・"
                    + "電話番号等は入れられません。")
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                Toggle("この手順の共有を許可する（任意）",
                       isOn: $shareOptIn)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-share")
                Button("手順を覚えさせる") { saveRecipe() }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-save-recipe")
                if !recipeNotice.isEmpty {
                    Text(recipeNotice)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }

                section("先回り提案")
                Toggle("先回り提案を使う",
                       isOn: $suggestEnabled)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-suggest-toggle")
                    .onChange(of: suggestEnabled) {
                        _, value in
                        UserDefaults.standard.set(
                            value,
                            forKey:
                                "aurea.improve7.suggestEnabled")
                    }
                Toggle("位置情報からの提案を許可する",
                       isOn: $locationConsent)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-location-consent")
                    .onChange(of: locationConsent) {
                        _, value in
                        UserDefaults.standard.set(
                            value,
                            forKey:
                                "aurea.improve7.locationConsent")
                    }
                Text("1日3回まで・3時間以上あけて・"
                    + "22時から7時は出しません。"
                    + "位置情報は許可した範囲だけ使います。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Button("買い物中の提案を試す") {
                    let hour = Calendar.current
                        .component(.hour, from: Date())
                    switch AureaImprove7
                        .decideSuggestion(
                            context: .shopping,
                            contextFromLocation: false,
                            settings: .init(
                                enabled: suggestEnabled,
                                locationConsent:
                                    locationConsent),
                            hour: hour, shownToday: 0,
                            hoursSinceLast: nil) {
                    case .suggest(let text):
                        suggestPreview = text
                    case .suppressed(let why):
                        suggestPreview =
                            "今は出しません（\(why.rawValue)）"
                    }
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier(
                    "improve7-suggest-preview")
                if !suggestPreview.isEmpty {
                    Text(suggestPreview)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }

                section("声の自然さと割り込み")
                Text("既定の声: "
                    + AureaImprove7.defaultVoiceLabel
                    + "。AUREAの読みは「"
                    + AureaImprove7.brandReading
                    + "」固定です。話している途中で"
                    + "「止めて」と言えば止まり、"
                    + "「うん」等の相づちでは止まりません。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Toggle("話の途中で割り込めるようにする",
                       isOn: $bargeInEnabled)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-barge-toggle")
                    .onChange(of: bargeInEnabled) {
                        _, value in
                        UserDefaults.standard.set(
                            value,
                            forKey:
                                "aurea.improve7.bargeIn")
                    }
                TextField("割り込みの言葉を試す（例: 止めて）",
                          text: $voiceTest)
                    .textFieldStyle(.roundedBorder)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-voice-test")
                Button("判定する") {
                    let d = AureaImprove7.decideBargeIn(
                        heard: voiceTest, speaking: true,
                        bargeInEnabled: bargeInEnabled,
                        emergencyStopped: false)
                    voiceNotice = "判定: \(d.rawValue)"
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier(
                    "improve7-voice-check")
                if !voiceNotice.isEmpty {
                    Text(voiceNotice)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }

                section("オフライン最低限")
                Text("電波がなくてもメモ・リマインダー・"
                    + "簡単な会話はこの端末で使えます。"
                    + "同期は接続が戻ってから、承認して"
                    + "行います（自動では送りません）。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                TextField("メモ（例: 牛乳を買う）",
                          text: $memoText)
                    .textFieldStyle(.roundedBorder)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-memo")
                Button("メモを保存する") { saveMemo() }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "improve7-save-memo")
                ForEach(offlineItems) { item in
                    Text("・[" + (item.kind == "memo"
                        ? "メモ" : "リマインダー") + "] "
                        + item.text
                        + (item.synced
                            ? "" : "（未同期）"))
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }
                if !offlineNotice.isEmpty {
                    Text(offlineNotice)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }
            }
            .padding(16)
        }
        .accessibilityIdentifier("improve7-sheet")
    }

    private func section(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(Theme.ink)
            .padding(.top, 6)
    }

    private func recipeRow(
        _ recipe: AureaImprove7.Recipe
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(recipe.title
                + (recipe.source == "template"
                    ? "（雛形）" : ""))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
            Text("合言葉: 「\(recipe.trigger)」・"
                + "\(recipe.steps.count)手順")
                .font(.caption)
                .foregroundStyle(Theme.ink2)
            Button("この手順を実行する") {
                runGoal(AureaImprove7
                    .executionGoal(recipe))
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier(
                "improve7-run-\(recipe.id)")
        }
    }

    private func saveRecipe() {
        let recipe = AureaImprove7.Recipe(
            id: "u-\(Int(Date().timeIntervalSince1970))",
            appName: appName, title: "",
            trigger: trigger,
            steps: stepsText.split(separator: "\n")
                .map(String.init),
            source: "user", shareOptIn: shareOptIn)
        guard let next = AureaImprove7.upsert(
            recipe, into: userRecipes) else {
            recipeNotice = AureaImprove7
                .validate(AureaImprove7.cleaned(recipe))
                .joined(separator: "\n")
            return
        }
        userRecipes = next
        AureaImprove7.saveUserRecipes(next)
        recipeNotice = "覚えました。次から「"
            + AureaImprove7.cleaned(recipe).trigger
            + "」で再現します（準備中）。"
        appName = ""; trigger = ""; stepsText = ""
        shareOptIn = false
    }

    private func saveMemo() {
        let nowMs = Int64(
            Date().timeIntervalSince1970 * 1000)
        guard let next = AureaImprove7.addOfflineItem(
            kind: "memo", text: memoText,
            nowMs: nowMs, dueMs: nil,
            into: offlineItems) else {
            offlineNotice =
                "保存できませんでした（個人情報は"
                + "入れられません）。"
            return
        }
        offlineItems = next
        AureaImprove7.saveOfflineItems(next)
        memoText = ""
        offlineNotice = "この端末に保存しました。"
    }
}
#endif
