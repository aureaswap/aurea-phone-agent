// スマホ容量クリーンアップ in-app screen
// (real scan wired 2026-12-27).
// Real total/free space, own cache and own files
// are measured on-device. Duplicate / large photo
// scan reads the library only after Photos
// permission; deletion runs only after in-app
// confirmation plus the system Photos dialog.
// Other apps' caches cannot be cleared from here
// (iOS limit, stated in-app). No automatic
// deletion, ever.
import Photos
import SwiftUI

struct AureaPhoneCleanupView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil
    @State private var storage:
        AureaPhoneCleanup.Storage? = nil
    @State private var ownCache: Int64 = 0
    @State private var candidates:
        [AureaPhoneCleanup.Candidate] = []
    @State private var scanning = false
    @State private var photoAccess:
        PHAuthorizationStatus =
        PHPhotoLibrary.authorizationStatus(
            for: .readWrite)
    @State private var confirmDelete = false
    @State private var confirmCache = false

    private var selectedCount: Int {
        candidates.filter(\.selected).count
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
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
                    memorySection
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
            Text(AureaPhoneCleanup.scanLabel)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Aurea.gold)
            Text(photoAccess == .authorized
                 || photoAccess == .limited
                 ? "写真の許可：あり（実走査できます）"
                 : AureaPhoneCleanup.permissionLabel)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Text(scanning
                 ? "走査中…（端末内だけ）"
                 : AureaPhoneCleanup
                    .scanSummary(candidates))
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
            Button("写真の許可をして実際に走査する") {
                requestAndScan()
            }
            .font(.system(size: 16, weight: .bold))
            .frame(maxWidth: .infinity, minHeight: 48)
            .disabled(scanning)
            .accessibilityIdentifier(
                "phone-cleanup-scan-photos")
            Button("許可なしで走査する（このアプリの分だけ）") {
                scan(includePhotos: false)
            }
            .font(.system(size: 15, weight: .bold))
            .frame(maxWidth: .infinity, minHeight: 48)
            .disabled(scanning)
            .accessibilityIdentifier(
                "phone-cleanup-scan-own")
            if candidates.isEmpty && !scanning {
                Text("候補は0件です。「実際に走査する」で"
                     + "この端末を数えます。")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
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
            Button("確認して選んだ分を削除する") {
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

    private func requestAndScan() {
        let status = PHPhotoLibrary
            .authorizationStatus(for: .readWrite)
        photoAccess = status
        if status == .authorized || status == .limited {
            scan(includePhotos: true)
            return
        }
        PHPhotoLibrary.requestAuthorization(
            for: .readWrite) { newStatus in
            DispatchQueue.main.async {
                photoAccess = newStatus
                if newStatus == .authorized
                    || newStatus == .limited {
                    scan(includePhotos: true)
                } else {
                    notice = AureaPhoneCleanup
                        .permissionLabel
                        + "設定アプリから許可できます。"
                    scan(includePhotos: false)
                }
            }
        }
    }

    private func scan(includePhotos: Bool) {
        guard !scanning else { return }
        scanning = true
        DispatchQueue.global(qos: .userInitiated)
            .async {
                var scanned = AureaPhoneCleanup
                    .ownFileCandidates()
                if includePhotos {
                    scanned.append(
                        contentsOf: photoCandidates())
                }
                var classified = AureaPhoneCleanup
                    .classifyScanned(scanned)
                // Own files under the media large bar
                // stay listed (real + deletable).
                let seen = Set(classified.map {
                    $0.locator ?? $0.id
                })
                for own in AureaPhoneCleanup
                    .ownFileCandidates()
                where !seen.contains(
                    own.locator ?? own.id) {
                    classified.append(own)
                }
                let result = Array(classified
                    .sorted { $0.bytes > $1.bytes }
                    .prefix(
                        AureaPhoneCleanup.maxCandidates))
                DispatchQueue.main.async {
                    candidates = result
                    scanning = false
                    refresh()
                }
            }
    }

    /// Real photo/video rows from the library.
    /// Size comes from the asset resources; no
    /// image data is loaded or uploaded.
    private func photoCandidates()
        -> [AureaPhoneCleanup.Candidate] {
        var rows: [AureaPhoneCleanup.Candidate] = []
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(
            key: "creationDate", ascending: false)]
        let assets = PHAsset.fetchAssets(
            with: options)
        assets.enumerateObjects { asset, _, _ in
            let resources = PHAssetResource
                .assetResources(for: asset)
            let bytes = resources.reduce(Int64(0)) {
                sum, resource in
                sum + Int64((resource.value(
                    forKey: "fileSize") as? NSNumber)?
                    .int64Value ?? 0)
            }
            if bytes <= 0 { return }
            let created = asset.creationDate.map {
                Int64($0.timeIntervalSince1970)
            } ?? 0
            let age = asset.creationDate.map {
                max(0, Int(Date()
                    .timeIntervalSince($0) / 86400))
            }
            rows.append(AureaPhoneCleanup.Candidate(
                id: asset.localIdentifier,
                name: resources.first?
                    .originalFilename ?? "写真・動画",
                category: .largeFiles,
                bytes: bytes,
                contentKey: AureaPhoneCleanup
                    .duplicateKey(
                        bytes: bytes,
                        width: asset.pixelWidth,
                        height: asset.pixelHeight,
                        createdSeconds: created),
                ageDays: age,
                locator: asset.localIdentifier))
        }
        return rows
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
        let selected = candidates.filter(\.selected)
        let ownFiles = selected.filter {
            ($0.locator ?? "").hasPrefix("/")
        }
        let photoIds = selected
            .filter { !($0.locator ?? "")
                .hasPrefix("/") }
            .compactMap(\.locator)
        var message = ""
        if !ownFiles.isEmpty {
            let result = AureaPhoneCleanup
                .deleteOwnFiles(ownFiles)
            message += "このアプリのファイルを"
                + "\(result.deleted)件・"
                + AureaPhoneCleanup
                    .formatBytes(result.bytes)
                + "削除しました。"
            if result.failed > 0 {
                message += "削除できなかった分："
                    + "\(result.failed)件。"
            }
        }
        if photoIds.isEmpty {
            notice = message
            scan(includePhotos:
                photoAccess == .authorized
                || photoAccess == .limited)
            return
        }
        // System Photos dialog is the final confirm.
        let assets = PHAsset.fetchAssets(
            withLocalIdentifiers: photoIds, options: nil)
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets(assets)
        }) { success, _ in
            DispatchQueue.main.async {
                notice = message
                    + (success
                       ? "写真・動画\(photoIds.count)件を"
                         + "削除しました。再走査で実数を"
                         + "確認してください。"
                       : "写真・動画の削除は実行されません"
                         + "でした（確認画面で止めたか、"
                         + "許可がありません）。")
                scan(includePhotos: true)
            }
        }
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

    // AI memory diagnosis (2026-12-27): diagnose first,
    // never delete automatically. Per-agent buckets;
    // moves back up first, verify destination, then
    // remove source. Keep-as-is items are recorded and
    // not flagged again. On-device wiring is preparing.
    private var memorySection: some View {
        section("AI記憶メモリの診断・クリーン（準備中）") {
            Text("置き場所の違い・二重持ち・矛盾・"
                 + "古い情報・残骸を診断して表で示し、"
                 + "消すかどうかは本人が選びます。"
                 + "勝手には消しません。")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            Text("記憶は共通とエージェント別に分けて"
                 + "保存します。移すときは先に"
                 + "バックアップを取り、移し先へ書けた"
                 + "ことを確認してから元を消します。")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            Text("秘密情報らしいものは件数だけ示し、"
                 + "内容は表示・複写・記録しません。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.gold)
        }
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
