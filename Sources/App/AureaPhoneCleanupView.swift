// スマホ容量クリーンアップ（準備中）in-app screen.
// Real total/free space and this app's own cache
// size are measured on-device; clearing own cache
// runs only after explicit confirmation. Duplicate
// photos / large files / old downloads are sample
// candidates until the permission scan is verified
// on a real device. Other apps' caches cannot be
// cleared from here (iOS limit, stated in-app).
// No automatic deletion, ever.
import SwiftUI

struct AureaPhoneCleanupView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil
    @State private var storage:
        AureaPhoneCleanup.Storage? = nil
    @State private var ownCache: Int64 = 0
    @State private var candidates:
        [AureaPhoneCleanup.Candidate] =
        AureaPhoneCleanup.sampleCandidates
    @State private var confirmDelete = false
    @State private var confirmCache = false

    private var selectedCount: Int {
        candidates.filter(\.selected).count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Image("VertFace")
                            .resizable().scaledToFill()
                            .frame(width: 36, height: 36)
                            .clipShape(Circle())
                            .overlay(Circle().strokeBorder(
                                Aurea.gold, lineWidth: 1.5))
                            .accessibilityHidden(true)
                        Text(AureaPhoneCleanup.title)
                            .font(.system(size: 22,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(AureaPhoneCleanup.preparing)
                            .font(.system(size: 12,
                                          weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Capsule()
                                .fill(Aurea.gold))
                    }
                    Text(AureaPhoneCleanup.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaPhoneCleanup
                        .irreversibleWarning)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.red)
                    Text(AureaPhoneCleanup.osLimitNote)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.gold)
                    if emergencyStopped {
                        Text("緊急停止中です。削除は実行しません。")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.red)
                    }
                    storageSection
                    cacheSection
                    candidateSection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaPhoneCleanup.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .onAppear { refresh() }
            .alert("お知らせ", isPresented: Binding(
                get: { notice != nil },
                set: { if !$0 { notice = nil } })) {
                Button("閉じる", role: .cancel) {
                    notice = nil
                }
            } message: {
                Text(notice ?? "")
            }
            .confirmationDialog(
                "選んだ候補を削除しますか？",
                isPresented: $confirmDelete,
                titleVisibility: .visible) {
                Button("削除する（復元できません）",
                       role: .destructive) {
                    deleteSelected(confirmed: true)
                }
                Button("やめる", role: .cancel) {}
            } message: {
                Text(AureaPhoneCleanup
                    .irreversibleWarning)
            }
            .confirmationDialog(
                "このアプリのキャッシュを消しますか？",
                isPresented: $confirmCache,
                titleVisibility: .visible) {
                Button("消す", role: .destructive) {
                    clearCache(confirmed: true)
                }
                Button("やめる", role: .cancel) {}
            } message: {
                Text("このアプリ自身のキャッシュだけを消します。"
                     + "他のアプリや写真は消えません。")
            }
        }
    }

    private func refresh() {
        storage = AureaPhoneCleanup.realStorage()
        ownCache = AureaPhoneCleanup.ownCacheBytes()
    }

    private var storageSection: some View {
        section("容量の内訳（実数）") {
            if let storage {
                Text(storage.line)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                Text("使用中 "
                     + AureaPhoneCleanup
                        .formatBytes(storage.usedBytes))
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
                ProgressView(
                    value: Double(storage.usedBytes),
                    total: Double(max(1, storage.totalBytes)))
                    .tint(Aurea.gold)
            } else {
                Text("容量を取得できませんでした（未確認）。")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            Button("再測定する") { refresh() }
                .font(.system(size: 15, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityIdentifier(
                    "phone-cleanup-refresh")
        }
    }

    private var cacheSection: some View {
        section("アプリキャッシュ") {
            Text("このアプリ自身のキャッシュ："
                 + AureaPhoneCleanup.formatBytes(ownCache)
                 + "（実数）")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
            Text("他のアプリのキャッシュはiPhoneの仕様で"
                 + "ここからは消せません。設定アプリの"
                 + "「一般 → iPhoneストレージ」から"
                 + "アプリごとに消してください。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Button("確認して自分のキャッシュを消す") {
                if emergencyStopped {
                    notice = AureaPhoneCleanup.gateNotice(
                        .blockedEmergencyStop)
                } else {
                    confirmCache = true
                }
            }
            .font(.system(size: 16, weight: .bold))
            .frame(maxWidth: .infinity, minHeight: 48)
            .accessibilityIdentifier(
                "phone-cleanup-clear-cache")
        }
    }

    private var candidateSection: some View {
        section("クリーンアップ候補") {
            Text(AureaPhoneCleanup.sampleLabel)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Aurea.gold)
            ForEach(
                AureaPhoneCleanup.Category.allCases,
                id: \.rawValue) { category in
                let rows = candidates.filter {
                    $0.category == category
                }
                if !rows.isEmpty {
                    Text(category.rawValue + "（"
                         + "\(rows.count)件・"
                         + AureaPhoneCleanup.formatBytes(
                            rows.reduce(0) { $0 + $1.bytes })
                         + "）")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    ForEach(rows) { row in
                        Button {
                            toggle(row)
                        } label: {
                            HStack(alignment: .top,
                                   spacing: 10) {
                                Image(systemName:
                                    row.selected
                                    ? "checkmark.square.fill"
                                    : "square")
                                    .foregroundStyle(Aurea.gold)
                                VStack(alignment: .leading,
                                       spacing: 2) {
                                    Text(row.name)
                                        .font(.system(
                                            size: 15,
                                            weight: .semibold))
                                        .foregroundStyle(.white)
                                        .multilineTextAlignment(
                                            .leading)
                                    Text(AureaPhoneCleanup
                                        .formatBytes(row.bytes)
                                        + (row.ageDays.map {
                                            "・\($0)日前"
                                          } ?? ""))
                                        .font(.system(size: 12))
                                        .foregroundStyle(
                                            Aurea.muted)
                                }
                                Spacer()
                            }
                            .frame(maxWidth: .infinity,
                                   alignment: .leading)
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier(
                            "phone-cleanup-" + row.id)
                    }
                }
            }
            Text("選択中 \(selectedCount)件・"
                 + AureaPhoneCleanup.formatBytes(
                    AureaPhoneCleanup
                        .selectedBytes(candidates)))
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            Button("確認して選んだ分を削除（準備中）") {
                let gate = AureaPhoneCleanup.deleteGate(
                    selectedCount: selectedCount,
                    userConfirmed: false,
                    emergencyStopped: emergencyStopped)
                if gate == .blockedNoConfirmation {
                    confirmDelete = true
                } else {
                    notice = AureaPhoneCleanup
                        .gateNotice(gate)
                }
            }
            .font(.system(size: 16, weight: .bold))
            .frame(maxWidth: .infinity, minHeight: 48)
            .accessibilityIdentifier("phone-cleanup-delete")
        }
    }

    private func toggle(
        _ row: AureaPhoneCleanup.Candidate
    ) {
        if let idx = candidates.firstIndex(
            where: { $0.id == row.id }) {
            candidates[idx].selected.toggle()
        }
    }

    private func deleteSelected(confirmed: Bool) {
        let gate = AureaPhoneCleanup.deleteGate(
            selectedCount: selectedCount,
            userConfirmed: confirmed,
            emergencyStopped: emergencyStopped)
        guard gate == .ready else {
            notice = AureaPhoneCleanup.gateNotice(gate)
            return
        }
        // Sample candidates only: real file deletion
        // stays 準備中 until the permission scan is
        // verified on a real device. Nothing real
        // is deleted here.
        let removed = candidates.filter(\.selected)
        candidates.removeAll { $0.selected }
        notice = "サンプル候補\(removed.count)件を一覧から外しました。"
            + "実ファイルの削除は準備中で、まだ実行していません。"
    }

    private func clearCache(confirmed: Bool) {
        let gate = AureaPhoneCleanup.deleteGate(
            selectedCount: 1,
            userConfirmed: confirmed,
            emergencyStopped: emergencyStopped)
        guard gate == .ready else {
            notice = AureaPhoneCleanup.gateNotice(gate)
            return
        }
        let removed = AureaPhoneCleanup.clearOwnCache()
        refresh()
        notice = "このアプリのキャッシュを"
            + AureaPhoneCleanup.formatBytes(removed)
            + "消しました。空き容量は再測定済みです。"
    }

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(.white)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16)
            .fill(Color.white.opacity(0.06)))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(Aurea.gold.opacity(0.35),
                          lineWidth: 1))
    }
}
