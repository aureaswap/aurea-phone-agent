// 司令塔 (preparing) in-app screen. See
// AureaCommandTower for the honest-state rules.
import SwiftUI

struct AureaCommandTowerView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("まとめて指示（準備中）")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.white)
                    Text("承認・通知・端末・緊急停止を" +
                         "1画面に。未読通知と端末連動は" +
                         "実数を表示します。承認キューは" +
                         "準備中で、この画面から実行" +
                         "されるものはありません。")
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaCommandTower.summaryLine(
                        AureaCommandTower.Snapshot()))
                        .font(.system(size: 15,
                                      weight: .bold))
                        .foregroundStyle(Aurea.gold)
                    AureaRealFeedSection(
                        emergencyStopped: emergencyStopped,
                        fullList: false)
                    if emergencyStopped {
                        Text("緊急停止中：すべての操作を" +
                             "拒否します。")
                            .font(.system(size: 15,
                                          weight: .bold))
                            .foregroundStyle(.red)
                    }
                    ForEach(
                        AureaCommandTower.sections,
                        id: \.title) { section in
                        VStack(alignment: .leading,
                               spacing: 8) {
                            Text(section.title + "（準備中）")
                                .font(.system(
                                    size: 16, weight: .bold))
                                .foregroundStyle(Color.white)
                            Text(section.desc)
                                .font(.system(size: 14))
                                .foregroundStyle(Aurea.muted)
                            Button("開く（準備中）") {
                                notice = emergencyStopped
                                    ? "緊急停止中のため" +
                                      "操作できません。"
                                    : "実配線は準備中です。" +
                                      "この画面から実行" +
                                      "されるものは" +
                                      "ありません。"
                            }
                            .frame(minHeight: 48)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity,
                               alignment: .leading)
                        .background(Aurea.card)
                        .clipShape(RoundedRectangle(
                            cornerRadius: 18))
                    }
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle("まとめて指示")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .alert("お知らせ", isPresented: Binding(
                get: { notice != nil },
                set: { if !$0 { notice = nil } })) {
                Button("閉じる") { notice = nil }
            } message: {
                Text(notice ?? "")
            }
        }
    }
}
