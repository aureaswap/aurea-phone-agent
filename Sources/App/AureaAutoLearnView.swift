// Autonomous learning screen (2026-12-26): real
// learned-procedure / success-rate counts, teach a
// procedure, review and delete, improvement loop
// board (observe -> propose -> prototype -> verify).
// Account sync stays 準備中.
#if !LAB_PAD
import SwiftUI

struct AureaAutoLearnView: View {
    var close: () -> Void = {}
    @ObservedObject private var prefs =
        AureaPhonePreferences.shared
    @State private var draft = ""
    @State private var loopDraft = ""

    var body: some View {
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
                            Text(proc.title +
                                 (proc.note.isEmpty
                                  ? "" : "（" + proc.note + "）") +
                                 " 成功\(proc.ok)" +
                                 "/失敗\(proc.fail)")
                                .font(.system(size: 14))
                                .frame(maxWidth: .infinity,
                                       alignment: .leading)
                            Button {
                                prefs.removeAutoLearnProc(
                                    at: index)
                            } label: {
                                Image(systemName: "trash")
                                    .frame(width: 44,
                                           height: 44)
                            }
                            .accessibilityLabel("この手順を消す")
                            .accessibilityIdentifier(
                                "auto-learn-delete-\(index)")
                        }
                    }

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
                            Text(AureaAutoLearn
                                .stages[item.stage] +
                                 ": " + item.title)
                                .font(.system(size: 14))
                                .frame(maxWidth: .infinity,
                                       alignment: .leading)
                            if item.stage < 3 {
                                Button("次の段階へ") {
                                    prefs.advanceAutoLearnLoop(
                                        at: index)
                                }
                                .frame(minHeight: 44)
                            }
                            Button {
                                prefs.removeAutoLearnLoop(
                                    at: index)
                            } label: {
                                Image(systemName: "trash")
                                    .frame(width: 44,
                                           height: 44)
                            }
                            .accessibilityLabel("この項目を消す")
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
}
#endif
