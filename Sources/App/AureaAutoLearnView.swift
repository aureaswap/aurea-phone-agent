// Autonomous learning screen (2026-12-26): real
// learned-procedure / success-rate counts, teach a
// procedure, review and delete, improvement loop
// board (observe -> propose -> prototype -> verify).
// Account sync stays 準備中.
//
// Added 2026-12-26 (source only; each new section
// keeps its 準備中 mark until real-device E2E):
// (1) unanswered-question refill queue with source
// URL and queued/learned state, (2) operation-failure
// patterns with advance warning (display only), (3)
// explicit preferences / tone / phrasing + work-type
// counts, (4) hour x app habit suggestion cards
// (proposal only, never auto-executed), (5) SNS post
// reaction counts aggregated by post type (real
// numbers only, no boost ordering). Every section
// shows real counts and supports individual delete
// plus a full reset.
#if !LAB_PAD
import SwiftUI

struct AureaAutoLearnView: View {
    var close: () -> Void = {}
    @ObservedObject private var prefs =
        AureaPhonePreferences.shared
    @State private var draft = ""
    @State private var loopDraft = ""
    @State private var gapDraft = ""
    @State private var gapSourceDraft = ""
    @State private var opAppDraft = ""
    @State private var opReasonDraft = ""
    @State private var opFixDraft = ""
    @State private var snsTitleDraft = ""
    @State private var snsLikesDraft = ""
    @State private var snsViewsDraft = ""
    @State private var snsBookmarksDraft = ""

    private var currentHour: Int {
        Calendar.current.component(.hour, from: Date())
    }

    @ViewBuilder
    private func sectionHeader(
        _ title: String, count: String,
        preparing: Bool = true
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
            if preparing {
                Text(AureaAutoLearn.preparing)
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Aurea.gold.opacity(0.25),
                        in: Capsule())
            }
            Spacer()
            Text(count)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Aurea.gold)
        }
    }

    @ViewBuilder
    private func noteText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(Aurea.muted)
    }

    @ViewBuilder
    private func deleteButton(
        label: String, identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: "trash")
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder
    private func resetButton(
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button("この節を全部消す", action: action)
            .font(.system(size: 13, weight: .semibold))
            .frame(minHeight: 44)
            .accessibilityIdentifier(identifier)
    }

    @ViewBuilder
    private func rowText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14))
            .frame(maxWidth: .infinity,
                   alignment: .leading)
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(AureaAutoLearn.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    let state = prefs.autoLearnState
                    Text("覚えた手順 \(state.procs.count)件" +
                         "／成功率 " +
                         (state.rate.map { "\($0)%" } ?? "—") +
                         "／成功 \(state.ok)・失敗 \(state.fail)" +
                         "／長期記憶 \(prefs.memoryNotes.count)件")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Aurea.gold)

                    Text("手順を教える")
                        .font(.system(size: 16, weight: .bold))
                    HStack(spacing: 8) {
                        TextField("例: 料金は先にUSDで見せて",
                                  text: $draft)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityIdentifier(
                                "auto-learn-input")
                        Button("覚える") {
                            prefs.teachAutoLearn(draft)
                            draft = ""
                        }
                        .frame(minHeight: 44)
                        .accessibilityIdentifier(
                            "auto-learn-add")
                    }
                    if state.procs.isEmpty {
                        Text(AureaAutoLearn.empty)
                            .font(.system(size: 14))
                            .foregroundStyle(Aurea.muted)
                    }
                    ForEach(Array(state.procs.enumerated()),
                            id: \.offset) { index, proc in
                        HStack(alignment: .top, spacing: 8) {
                            rowText(proc.title +
                                 (proc.note.isEmpty
                                  ? "" : "（" + proc.note + "）") +
                                 " 成功\(proc.ok)" +
                                 "/失敗\(proc.fail)")
                            deleteButton(
                                label: "この手順を消す",
                                identifier:
                                    "auto-learn-delete-\(index)"
                            ) {
                                prefs.removeAutoLearnProc(
                                    at: index)
                            }
                        }
                    }

                    gapSection(state)
                    opFailSection(state)
                    prefSection(state)
                    habitSection(state)
                    snsSection(state)

                    Text("改善ループ")
                        .font(.system(size: 16, weight: .bold))
                    Text(AureaAutoLearn.loopNote)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaAutoLearn.stages.enumerated()
                        .map { i, name in
                            "\(name) " +
                            "\(state.loop.filter { $0.stage == i }.count)"
                        }
                        .joined(separator: " → "))
                        .font(.system(size: 15, weight: .bold))
                    HStack(spacing: 8) {
                        TextField("観察したこと・改善案を追加",
                                  text: $loopDraft)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityIdentifier(
                                "auto-learn-loop-input")
                        Button("追加") {
                            prefs.addAutoLearnLoop(loopDraft)
                            loopDraft = ""
                        }
                        .frame(minHeight: 44)
                        .accessibilityIdentifier(
                            "auto-learn-loop-add")
                    }
                    ForEach(Array(state.loop.enumerated()),
                            id: \.offset) { index, item in
                        HStack(alignment: .top, spacing: 8) {
                            rowText(AureaAutoLearn
                                .stages[item.stage] +
                                 ": " + item.title)
                            if item.stage < 3 {
                                Button("次の段階へ") {
                                    prefs.advanceAutoLearnLoop(
                                        at: index)
                                }
                                .frame(minHeight: 44)
                            }
                            deleteButton(
                                label: "この項目を消す",
                                identifier:
                                    "auto-learn-loop-delete-\(index)"
                            ) {
                                prefs.removeAutoLearnLoop(
                                    at: index)
                            }
                        }
                    }

                    Text(AureaAutoLearn.preparing + ": " +
                         AureaAutoLearn.syncNote)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                    Button("閉じる") { close() }
                        .frame(maxWidth: .infinity,
                               minHeight: 44)
                }
                .padding(20)
            }
            .navigationTitle(AureaAutoLearn.title)
            .accessibilityIdentifier("auto-learn-sheet")
        }
    }

    // MARK: - (1) Unanswered-question refill queue

    @ViewBuilder
    private func gapSection(
        _ state: AureaAutoLearn.State
    ) -> some View {
        let queued = state.gaps.filter {
            $0.status == "queued"
        }.count
        let learned = state.gaps.count - queued
        sectionHeader(
            AureaAutoLearn.gapTitle,
            count: "補充待ち \(queued)件" +
                "／学習済み \(learned)件")
        noteText(AureaAutoLearn.gapNote)
        TextField("答えられなかった質問",
                  text: $gapDraft)
            .textFieldStyle(.roundedBorder)
            .accessibilityIdentifier("auto-learn-gap-input")
        HStack(spacing: 8) {
            TextField("出典URL（任意）",
                      text: $gapSourceDraft)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.URL)
                .autocorrectionDisabled()
                .accessibilityIdentifier(
                    "auto-learn-gap-source")
            Button("補充待ちに入れる") {
                prefs.addAutoLearnGap(
                    gapDraft, sourceURL: gapSourceDraft)
                gapDraft = ""
                gapSourceDraft = ""
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("auto-learn-gap-add")
        }
        if state.gaps.isEmpty {
            noteText("補充待ちの質問はまだありません。")
        }
        ForEach(Array(state.gaps.enumerated()),
                id: \.offset) { index, gap in
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top, spacing: 8) {
                    rowText(
                        (gap.status == "learned"
                         ? "学習済み: " : "補充待ち: ") +
                        gap.question +
                        " 弱かった\(gap.weak)" +
                        "／調べた\(gap.researched)" +
                        "／再発\(gap.repeats)")
                    deleteButton(
                        label: "この質問を消す",
                        identifier:
                            "auto-learn-gap-delete-\(index)"
                    ) {
                        prefs.removeAutoLearnGap(at: index)
                    }
                }
                if !gap.sourceURL.isEmpty {
                    noteText("出典: " + gap.sourceURL)
                }
                if gap.status == "queued" {
                    Button("学習済みにする") {
                        prefs.markAutoLearnGapLearned(
                            at: index,
                            sourceURL: gapSourceDraft)
                        gapSourceDraft = ""
                    }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "auto-learn-gap-learned-\(index)")
                }
            }
        }
        if !state.gaps.isEmpty {
            resetButton(identifier: "auto-learn-gap-reset") {
                prefs.clearAutoLearnGaps()
            }
        }
    }

    // MARK: - (2) Operation-failure patterns

    @ViewBuilder
    private func opFailSection(
        _ state: AureaAutoLearn.State
    ) -> some View {
        sectionHeader(
            AureaAutoLearn.opFailTitle,
            count: "\(state.opFails.count)件" +
                "／失敗合計 " +
                "\(state.opFails.reduce(0) { $0 + $1.count })回")
        noteText(AureaAutoLearn.opFailNote)
        HStack(spacing: 8) {
            TextField("アプリ", text: $opAppDraft)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier(
                    "auto-learn-opfail-app")
            TextField("失敗理由", text: $opReasonDraft)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier(
                    "auto-learn-opfail-reason")
        }
        HStack(spacing: 8) {
            TextField("直った手順", text: $opFixDraft)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier(
                    "auto-learn-opfail-fix")
            Button("覚える") {
                prefs.addAutoLearnOpFail(
                    app: opAppDraft,
                    reason: opReasonDraft,
                    fix: opFixDraft)
                opAppDraft = ""
                opReasonDraft = ""
                opFixDraft = ""
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("auto-learn-opfail-add")
        }
        if state.opFails.isEmpty {
            noteText("操作失敗はまだ記録がありません。")
        }
        ForEach(Array(state.opFails.enumerated()),
                id: \.offset) { index, fail in
            HStack(alignment: .top, spacing: 8) {
                rowText(
                    fail.app + ": " + fail.reason +
                    "（\(fail.count)回）" +
                    (fail.fix.isEmpty
                     ? " 直った手順は未記録"
                     : " 次回は先に「" + fail.fix + "」"))
                deleteButton(
                    label: "この失敗パターンを消す",
                    identifier:
                        "auto-learn-opfail-delete-\(index)"
                ) {
                    prefs.removeAutoLearnOpFail(at: index)
                }
            }
        }
        if !state.opFails.isEmpty {
            resetButton(
                identifier: "auto-learn-opfail-reset"
            ) {
                prefs.clearAutoLearnOpFails()
            }
        }
    }

    // MARK: - (3) Preferences, tone, work types

    @ViewBuilder
    private func prefSection(
        _ state: AureaAutoLearn.State
    ) -> some View {
        sectionHeader(
            AureaAutoLearn.prefTitle,
            count: "好み \(state.prefs.count)件" +
                "／作業の型 \(state.workTypes.count)種")
        noteText(AureaAutoLearn.prefNote)
        if state.prefs.isEmpty {
            noteText("好みはまだ覚えていません。" +
                     "「返事は短くして」のように" +
                     "言われた分だけ覚えます。")
        }
        ForEach(Array(state.prefs.enumerated()),
                id: \.offset) { index, pref in
            HStack(alignment: .top, spacing: 8) {
                rowText(
                    AureaAutoLearn.prefLabel(pref.key) +
                    ": " + pref.value +
                    "（言われた回数 \(pref.count)）")
                deleteButton(
                    label: "この好みを消す",
                    identifier:
                        "auto-learn-pref-delete-\(index)"
                ) {
                    prefs.removeAutoLearnPref(at: index)
                }
            }
        }
        if !state.workTypes.isEmpty {
            noteText("よく頼む作業の型（実数）")
            ForEach(Array(state.workTypes.enumerated()),
                    id: \.offset) { index, work in
                HStack(alignment: .top, spacing: 8) {
                    rowText(work.name +
                            " \(work.count)回")
                    deleteButton(
                        label: "この作業の型を消す",
                        identifier:
                            "auto-learn-work-delete-\(index)"
                    ) {
                        prefs.removeAutoLearnWorkType(
                            at: index)
                    }
                }
            }
        }
        if !state.prefs.isEmpty || !state.workTypes.isEmpty {
            resetButton(identifier: "auto-learn-pref-reset") {
                prefs.clearAutoLearnPrefs()
            }
        }
    }

    // MARK: - (4) Habit suggestion cards

    @ViewBuilder
    private func habitSection(
        _ state: AureaAutoLearn.State
    ) -> some View {
        sectionHeader(
            AureaAutoLearn.habitTitle,
            count: "記録 \(state.habits.count)件" +
                "／合計 " +
                "\(state.habits.reduce(0) { $0 + $1.count })回")
        noteText(AureaAutoLearn.habitNote)
        let suggestions = AureaAutoLearn.habitSuggestions(
            state, hour: currentHour)
        if suggestions.isEmpty {
            noteText("今の時間帯（\(currentHour)時台）の" +
                     "提案はまだありません。")
        }
        ForEach(Array(suggestions.enumerated()),
                id: \.offset) { index, card in
            rowText("提案: " + card)
                .padding(10)
                .background(
                    Aurea.gold.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 10))
                .accessibilityIdentifier(
                    "auto-learn-habit-card-\(index)")
        }
        ForEach(Array(state.habits.enumerated()),
                id: \.offset) { index, habit in
            HStack(alignment: .top, spacing: 8) {
                rowText("\(habit.hour)時台 " + habit.app +
                        " \(habit.count)回")
                deleteButton(
                    label: "この記録を消す",
                    identifier:
                        "auto-learn-habit-delete-\(index)"
                ) {
                    prefs.removeAutoLearnHabit(at: index)
                }
            }
        }
        if !state.habits.isEmpty {
            resetButton(
                identifier: "auto-learn-habit-reset"
            ) {
                prefs.clearAutoLearnHabits()
            }
        }
    }

    // MARK: - (5) SNS post reactions

    @ViewBuilder
    private func snsSection(
        _ state: AureaAutoLearn.State
    ) -> some View {
        sectionHeader(
            AureaAutoLearn.snsTitle,
            count: "投稿 \(state.snsPosts.count)件" +
                "／いいね合計 " +
                "\(state.snsPosts.reduce(0) { $0 + $1.likes })" +
                "／閲覧合計 " +
                "\(state.snsPosts.reduce(0) { $0 + $1.views })" +
                "／ブックマーク合計 " +
                "\(state.snsPosts.reduce(0) { $0 + $1.bookmarks })")
        noteText(AureaAutoLearn.snsNote)
        TextField("投稿タイトル", text: $snsTitleDraft)
            .textFieldStyle(.roundedBorder)
            .accessibilityIdentifier("auto-learn-sns-title")
        HStack(spacing: 8) {
            TextField("いいね", text: $snsLikesDraft)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)
                .accessibilityIdentifier(
                    "auto-learn-sns-likes")
            TextField("閲覧", text: $snsViewsDraft)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)
                .accessibilityIdentifier(
                    "auto-learn-sns-views")
            TextField("ブックマーク",
                      text: $snsBookmarksDraft)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)
                .accessibilityIdentifier(
                    "auto-learn-sns-bookmarks")
            Button("記録") {
                prefs.addAutoLearnSnsPost(
                    title: snsTitleDraft,
                    likes: Int(snsLikesDraft) ?? 0,
                    views: Int(snsViewsDraft) ?? 0,
                    bookmarks: Int(snsBookmarksDraft) ?? 0)
                snsTitleDraft = ""
                snsLikesDraft = ""
                snsViewsDraft = ""
                snsBookmarksDraft = ""
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("auto-learn-sns-add")
        }
        let stats = AureaAutoLearn.snsTypeStats(state)
        if !stats.isEmpty {
            noteText("伸びた型（実数の集計）")
            ForEach(Array(stats.enumerated()),
                    id: \.offset) { _, stat in
                rowText(
                    stat.type + " \(stat.posts)件" +
                    " いいね\(stat.likes)" +
                    "／閲覧\(stat.views)" +
                    "／ブックマーク\(stat.bookmarks)" +
                    "（1件平均 いいね" +
                    "\(stat.likes / max(1, stat.posts))）")
            }
        }
        if state.snsPosts.isEmpty {
            noteText("投稿の反応はまだ記録がありません。")
        }
        ForEach(Array(state.snsPosts.enumerated()),
                id: \.offset) { index, post in
            HStack(alignment: .top, spacing: 8) {
                rowText(
                    post.title +
                    "（" + AureaAutoLearn
                        .snsPostType(post.title) + "）" +
                    " いいね\(post.likes)" +
                    "／閲覧\(post.views)" +
                    "／ブックマーク\(post.bookmarks)")
                deleteButton(
                    label: "この投稿記録を消す",
                    identifier:
                        "auto-learn-sns-delete-\(index)"
                ) {
                    prefs.removeAutoLearnSnsPost(at: index)
                }
            }
        }
        if !state.snsPosts.isEmpty {
            resetButton(identifier: "auto-learn-sns-reset") {
                prefs.clearAutoLearnSnsPosts()
            }
        }
    }
}
#endif
