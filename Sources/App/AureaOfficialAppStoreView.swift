// 公式アプリ一覧と更新の入口 in-app screen
// (2026-12-26): official / approved apps only,
// approved third-party apps 0件 plus an explicit
// sample, installed version from the bundle, update
// check against the latest known build, and the
// review / signing / inspection entrance. Real
// distribution / install / intake stays 準備中;
// actions pass the approval gate and do nothing
// during emergency stop. Ships in the next build.
#if !LAB_PAD
import SwiftUI

struct AureaOfficialAppStoreView: View {
    var emergencyStopped: Bool = false
    /// Menu preparing state: list / update-check
    /// pills follow it; real distribution and review
    /// intake stay 準備中 either way.
    var preparing: Bool = true
    var close: () -> Void = {}
    @State private var updateResult: [String] = []
    @State private var notice: String? = nil
    @State private var pendingAction: String? = nil

    private var versionName: String? {
        Bundle.main.infoDictionary?[
            "CFBundleShortVersionString"] as? String
    }

    private var build: Int? {
        (Bundle.main.infoDictionary?["CFBundleVersion"]
            as? String).flatMap(Int.init)
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(AureaOfficialAppStore.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    if emergencyStopped {
                        Text(AureaOfficialAppStore
                            .emergencyLine)
                            .font(.system(
                                size: 14, weight: .bold))
                            .foregroundStyle(Aurea.gold)
                    }

                    section(
                        AureaOfficialAppStore.officialTitle,
                        preparing: preparing) {
                        ForEach(AureaOfficialAppStore
                            .officialApps(
                                versionName: versionName,
                                build: build)) { entry in
                            Text(entry.name)
                                .font(.system(
                                    size: 15, weight: .bold))
                                .foregroundStyle(.white)
                            Text(entry.detail)
                                .font(.system(size: 14))
                                .foregroundStyle(Aurea.muted)
                            actionButton(
                                "更新する（準備中）",
                                gold: true,
                                id: "app-store-update") {
                                gated("AUREA Diveを更新する")
                            }
                        }
                    }

                    section(
                        AureaOfficialAppStore.approvedTitle,
                        preparing: preparing) {
                        Text(AureaOfficialAppStore
                            .approvedZeroLine)
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                        Text(AureaOfficialAppStore
                            .sampleEntry.name)
                            .font(.system(
                                size: 15, weight: .bold))
                            .foregroundStyle(.white)
                        Text(AureaOfficialAppStore
                            .sampleEntry.detail)
                            .font(.system(size: 14))
                            .foregroundStyle(Aurea.muted)
                        actionButton(
                            "インストール（サンプル・不可）",
                            gold: false,
                            id: "app-store-sample") {
                            notice = AureaOfficialAppStore
                                .sampleLine
                        }
                    }

                    section(
                        AureaOfficialAppStore.updateTitle,
                        preparing: preparing) {
                        Text(AureaOfficialAppStore
                            .versionLine(
                                versionName: versionName,
                                build: build))
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                        actionButton(
                            AureaOfficialAppStore.checkLabel,
                            gold: true,
                            id: "app-store-check") {
                            updateResult =
                                AureaOfficialAppStore
                                .updateCheckLines(
                                    currentBuild: build,
                                    latestKnownBuild:
                                        AureaOfficialAppStore
                                        .latestKnownIosBuild,
                                    latestKnownVersion:
                                        AureaOfficialAppStore
                                        .latestKnownIosVersion)
                        }
                        ForEach(updateResult, id: \.self) {
                            line in
                            Text(line)
                                .font(.system(size: 14))
                                .foregroundStyle(Aurea.muted)
                        }
                    }

                    section(
                        AureaOfficialAppStore.reviewTitle,
                        preparing: true) {
                        ForEach(AureaOfficialAppStore
                            .reviewChecklist, id: \.self) {
                            line in
                            Text("・" + line)
                                .font(.system(size: 14))
                                .foregroundStyle(Aurea.muted)
                        }
                        actionButton(
                            AureaOfficialAppStore
                                .reviewOpenLabel,
                            gold: false,
                            id: "app-store-review") {
                            gated("審査・検査の入口を開く")
                        }
                    }

                    if let notice {
                        Text(notice)
                            .font(.system(size: 14))
                            .foregroundStyle(Aurea.gold)
                    }
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(preparing
                ? AureaOfficialAppStore.title
                : "公式アプリと更新")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .confirmationDialog(
                AureaOfficialAppStore.title,
                isPresented: Binding(
                    get: { pendingAction != nil },
                    set: { if !$0 { pendingAction = nil } }),
                titleVisibility: .visible
            ) {
                Button("許可") {
                    pendingAction = nil
                    notice = AureaOfficialAppStore
                        .approvedButPreparingLine
                }
                Button("許可しない", role: .cancel) {
                    pendingAction = nil
                }
            } message: {
                Text((pendingAction ?? "") + "\n"
                     + AureaOfficialAppStore.approvalAsk)
            }
        }
        .accessibilityIdentifier("app-store-sheet")
    }

    private func gated(_ actionLabel: String) {
        guard AureaOfficialAppStore.canOperate(
            emergencyStopped: emergencyStopped) else {
            notice = AureaOfficialAppStore.emergencyLine
            return
        }
        pendingAction = actionLabel
    }

    private func actionButton(
        _ label: String, gold: Bool, id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 15, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(InstrumentKey(
            fill: gold ? Aurea.gold : Aurea.card))
        .accessibilityIdentifier(id)
    }

    private func section(
        _ title: String, preparing: Bool,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                if preparing {
                    Text(AureaOfficialAppStore.preparing)
                        .font(.system(
                            size: 12, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Capsule()
                            .fill(Aurea.gold))
                }
            }
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.line, lineWidth: 1))
    }
}
#endif
