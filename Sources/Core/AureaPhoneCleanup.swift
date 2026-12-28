// スマホ容量クリーンアップ (2026-12-26, real scan
// wired 2026-12-27).
// One screen that shows real storage numbers and
// cleanup candidates, and deletes ONLY after the
// user confirms each batch. No automatic deletion.
//
// Real on-device wiring:
// - Total/free volume space, own caches/tmp size
//   + clear, and own-sandbox large/old files are
//   measured and deleted for real after confirm.
// - Duplicate-photo / large-media scan reads the
//   photo library ONLY after the user grants
//   Photos permission from this screen. Duplicate
//   = same size + dimensions + creation time (a
//   candidate, labelled as such; check before
//   deleting). Deletion goes through
//   PHPhotoLibrary, which shows its own system
//   confirmation; re-scan verifies counts.
// Honest OS limit (shown in-app): other apps'
// caches cannot be cleared from here (Settings ->
// General -> iPhone Storage). Deleted items
// cannot be restored from inside the app.
// Emergency stop blocks every deletion.
import Foundation

enum AureaPhoneCleanup {
    static let title = "容量クリーンアップ"
    static let preparing = "準備中"
    static let note =
        "空き容量と内訳を実数で表示し、重複写真・"
        + "大きなファイル・古いダウンロード・アプリキャッシュの"
        + "候補を一覧にします。削除は本人が確認した分だけです。"
        + "自動削除はしません。"
    static let irreversibleWarning =
        "削除したものはこのアプリからは復元できません。"
        + "必要な写真やファイルが混ざっていないか、"
        + "確認してから削除してください。"
    static let osLimitNote =
        "iPhoneの仕様で、他のアプリのキャッシュは"
        + "このアプリからは消せません（設定 → 一般 → "
        + "iPhoneストレージから各アプリごとに消します）。"
        + "重複写真・大きなファイルの走査は写真の許可が必要です。"
        + "重複候補は「同じ大きさ・寸法・撮影日時」の候補です。"
        + "消す前に中身を確認してください。"

    enum Category: String, Equatable, CaseIterable {
        case duplicatePhotos = "重複写真"
        case largeFiles = "大きなファイル"
        case oldDownloads = "古いダウンロード"
        case appCache = "アプリキャッシュ"
    }

    struct Candidate: Equatable, Identifiable {
        let id: String
        let name: String
        let category: Category
        let bytes: Int64
        /// Same content hash => duplicate group key.
        var contentKey: String? = nil
        /// Days since last opened/modified, if known.
        var ageDays: Int? = nil
        var selected: Bool = false
        /// PHAsset localIdentifier or own file path.
        var locator: String? = nil
    }

    struct Storage: Equatable {
        let totalBytes: Int64
        let freeBytes: Int64
        var usedBytes: Int64 { max(0, totalBytes - freeBytes) }
        var freePercent: Int {
            guard totalBytes > 0 else { return 0 }
            return Int((Double(freeBytes)
                / Double(totalBytes) * 100).rounded())
        }
        var line: String {
            "空き \(formatBytes(freeBytes)) / 全体 "
                + "\(formatBytes(totalBytes))"
                + "（空き\(freePercent)%）"
        }
    }

    static func formatBytes(_ bytes: Int64) -> String {
        let units = ["B", "KB", "MB", "GB", "TB"]
        var value = Double(max(0, bytes))
        var idx = 0
        while value >= 1024 && idx < units.count - 1 {
            value /= 1024
            idx += 1
        }
        if idx == 0 { return "\(Int(value)) B" }
        return String(format: "%.1f %@", value, units[idx])
    }

    /// Duplicate groups: same contentKey, 2+ items.
    /// The first (kept) copy is never a candidate;
    /// only the extra copies are returned.
    static func duplicateExtras(
        _ items: [Candidate]
    ) -> [Candidate] {
        var groups: [String: [Candidate]] = [:]
        for item in items {
            guard let key = item.contentKey,
                  !key.isEmpty else { continue }
            groups[key, default: []].append(item)
        }
        var extras: [Candidate] = []
        for (_, group) in groups where group.count > 1 {
            extras.append(contentsOf: group.dropFirst())
        }
        return extras.sorted { $0.bytes > $1.bytes }
    }

    /// Large files at or above the threshold,
    /// biggest first.
    static func largeFiles(
        _ items: [Candidate],
        thresholdBytes: Int64 = 100 * 1024 * 1024
    ) -> [Candidate] {
        items.filter { $0.bytes >= thresholdBytes }
            .sorted { $0.bytes > $1.bytes }
    }

    /// Downloads not touched for at least `days`.
    static func oldDownloads(
        _ items: [Candidate], days: Int = 90
    ) -> [Candidate] {
        items.filter {
            $0.category == .oldDownloads
                && ($0.ageDays ?? 0) >= days
        }.sorted { $0.bytes > $1.bytes }
    }

    static func selectedBytes(
        _ items: [Candidate]
    ) -> Int64 {
        items.filter(\.selected)
            .reduce(0) { $0 + $1.bytes }
    }

    enum DeleteGate: Equatable {
        case blockedEmergencyStop
        case blockedNothingSelected
        case blockedNoConfirmation
        case ready
    }

    /// Deletion runs only with a selection AND an
    /// explicit user confirmation. Never automatic.
    static func deleteGate(
        selectedCount: Int,
        userConfirmed: Bool,
        emergencyStopped: Bool
    ) -> DeleteGate {
        if emergencyStopped { return .blockedEmergencyStop }
        if selectedCount <= 0 { return .blockedNothingSelected }
        if !userConfirmed { return .blockedNoConfirmation }
        return .ready
    }

    static func gateNotice(_ gate: DeleteGate) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。削除は実行しません。"
        case .blockedNothingSelected:
            return "削除する候補が選ばれていません。"
        case .blockedNoConfirmation:
            return "削除前の本人確認が必要です。"
        case .ready:
            return "確認済みの分だけ削除します。"
        }
    }

    static let scanLabel =
        "候補はこの端末を実際に走査した実数です。"
        + "写真・動画は許可した範囲だけ数えます。"
    static let permissionLabel =
        "写真の許可がまだありません。許可すると"
        + "重複写真・大きなファイルを実際に走査します"
        + "（端末内だけ・送信なし）。"
    /// Rendering/scan cap: biggest candidates first.
    static let maxCandidates = 200
    static let largeBytes: Int64 = 100 * 1024 * 1024
    static let ownLargeBytes: Int64 = 10 * 1024 * 1024

    /// Duplicate-candidate key: size+dimensions+date.
    static func duplicateKey(
        bytes: Int64, width: Int, height: Int,
        createdSeconds: Int64
    ) -> String? {
        guard bytes > 0, width > 0, height > 0,
              createdSeconds > 0 else { return nil }
        return "\(bytes)/\(width)x\(height)"
            + "/\(createdSeconds)"
    }

    /// Raw scanned rows -> candidate list: duplicate
    /// extras (first copy kept), large files, old
    /// downloads; de-duplicated, biggest first.
    static func classifyScanned(
        _ scanned: [Candidate],
        cap: Int = maxCandidates
    ) -> [Candidate] {
        var picked: [String: Candidate] = [:]
        var order: [String] = []
        func add(_ item: Candidate, _ category: Category) {
            let key = item.locator ?? item.id
            if picked[key] == nil {
                var copy = item
                copy = Candidate(
                    id: copy.id, name: copy.name,
                    category: category, bytes: copy.bytes,
                    contentKey: copy.contentKey,
                    ageDays: copy.ageDays,
                    selected: copy.selected,
                    locator: copy.locator)
                picked[key] = copy
                order.append(key)
            }
        }
        for item in duplicateExtras(scanned) {
            add(item, .duplicatePhotos)
        }
        for item in largeFiles(scanned) {
            add(item, .largeFiles)
        }
        for item in oldDownloads(scanned) {
            add(item, .oldDownloads)
        }
        return order.compactMap { picked[$0] }
            .sorted { $0.bytes > $1.bytes }
            .prefix(cap).map { $0 }
    }

    static func scanSummary(
        _ items: [Candidate]
    ) -> String {
        "候補\(items.count)件・合計"
            + formatBytes(
                items.reduce(0) { $0 + $1.bytes })
            + "（実走査）"
    }

    /// Own-sandbox files (no permission): large or
    /// old files under Documents. Caches/tmp are
    /// handled by the cache card.
    static func ownFileCandidates() -> [Candidate] {
        let fm = FileManager.default
        guard let docs = fm.urls(
            for: .documentDirectory,
            in: .userDomainMask).first
        else { return [] }
        var rows: [Candidate] = []
        let now = Date()
        guard let walker = fm.enumerator(
            at: docs,
            includingPropertiesForKeys: [
                .fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles])
        else { return [] }
        for case let file as URL in walker {
            let values = try? file.resourceValues(
                forKeys: [.fileSizeKey,
                          .contentModificationDateKey])
            let bytes = Int64(values?.fileSize ?? 0)
            let modified =
                values?.contentModificationDate ?? now
            let age = max(
                0, Int(now.timeIntervalSince(modified)
                    / 86400))
            if bytes >= ownLargeBytes || age >= 90 {
                rows.append(Candidate(
                    id: file.path,
                    name: file.lastPathComponent
                        + "（このアプリのファイル）",
                    category: bytes >= largeBytes
                        ? .largeFiles : .oldDownloads,
                    bytes: bytes, ageDays: age,
                    locator: file.path))
            }
        }
        return rows.sorted { $0.bytes > $1.bytes }
    }

    /// Delete own-sandbox files only. Paths outside
    /// Documents are refused. Returns real counts.
    /// Caller must have passed deleteGate == .ready.
    static func deleteOwnFiles(
        _ selected: [Candidate]
    ) -> (deleted: Int, bytes: Int64, failed: Int) {
        let fm = FileManager.default
        let docsPath = fm.urls(
            for: .documentDirectory,
            in: .userDomainMask).first?.path ?? ""
        var deleted = 0
        var bytes: Int64 = 0
        var failed = 0
        for item in selected {
            guard let path = item.locator,
                  !docsPath.isEmpty,
                  path.hasPrefix(docsPath + "/")
            else { failed += 1; continue }
            do {
                try fm.removeItem(atPath: path)
                deleted += 1
                bytes += item.bytes
            } catch {
                failed += 1
            }
        }
        return (deleted, bytes, failed)
    }

    /// Real total/free volume space of this device.
    static func realStorage() -> Storage? {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        guard let values = try? url.resourceValues(
            forKeys: [.volumeTotalCapacityKey,
                      .volumeAvailableCapacityForImportantUsageKey]),
              let total = values.volumeTotalCapacity,
              let free = values
                .volumeAvailableCapacityForImportantUsage
        else { return nil }
        return Storage(totalBytes: Int64(total),
                       freeBytes: Int64(free))
    }

    /// Real size of this app's own caches + tmp.
    static func ownCacheBytes() -> Int64 {
        let fm = FileManager.default
        var roots: [URL] = []
        if let caches = fm.urls(
            for: .cachesDirectory,
            in: .userDomainMask).first {
            roots.append(caches)
        }
        roots.append(fm.temporaryDirectory)
        var total: Int64 = 0
        for root in roots {
            guard let walker = fm.enumerator(
                at: root,
                includingPropertiesForKeys: [.fileSizeKey],
                options: [.skipsHiddenFiles])
            else { continue }
            for case let file as URL in walker {
                let size = (try? file.resourceValues(
                    forKeys: [.fileSizeKey]))?.fileSize ?? 0
                total += Int64(size)
            }
        }
        return total
    }

    /// Clears ONLY this app's own caches/tmp.
    /// Returns bytes actually removed. Caller must
    /// have passed deleteGate == .ready first.
    @discardableResult
    static func clearOwnCache() -> Int64 {
        let before = ownCacheBytes()
        let fm = FileManager.default
        var roots: [URL] = []
        if let caches = fm.urls(
            for: .cachesDirectory,
            in: .userDomainMask).first {
            roots.append(caches)
        }
        roots.append(fm.temporaryDirectory)
        for root in roots {
            let children = (try? fm.contentsOfDirectory(
                at: root, includingPropertiesForKeys: nil))
                ?? []
            for child in children {
                try? fm.removeItem(at: child)
            }
        }
        return max(0, before - ownCacheBytes())
    }

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Storage cleanup", "In preparation", "Free space", "Duplicate photos", "Large files", "Old downloads", "App cache", "Delete selected"],
        "ja": ["容量クリーンアップ", "準備中", "空き容量", "重複写真", "大きなファイル", "古いダウンロード", "アプリキャッシュ", "選んだ分を削除"],
        "zh-cn": ["存储清理", "准备中", "可用空间", "重复照片", "大文件", "旧下载", "应用缓存", "删除所选"],
        "zh-tw": ["儲存清理", "準備中", "可用空間", "重複照片", "大檔案", "舊下載", "應用程式快取", "刪除所選"],
        "ko": ["용량 정리", "준비 중", "빈 공간", "중복 사진", "큰 파일", "오래된 다운로드", "앱 캐시", "선택 삭제"],
        "es": ["Limpieza de almacenamiento", "En preparación", "Espacio libre", "Fotos duplicadas", "Archivos grandes", "Descargas antiguas", "Caché de apps", "Borrar selección"],
        "fr": ["Nettoyage du stockage", "En préparation", "Espace libre", "Photos en double", "Gros fichiers", "Anciens téléchargements", "Cache des apps", "Supprimer la sélection"],
        "de": ["Speicherbereinigung", "In Vorbereitung", "Freier Speicher", "Doppelte Fotos", "Große Dateien", "Alte Downloads", "App-Cache", "Auswahl löschen"],
        "pt": ["Limpeza de armazenamento", "Em preparação", "Espaço livre", "Fotos duplicadas", "Arquivos grandes", "Downloads antigos", "Cache de apps", "Apagar seleção"],
        "ru": ["Очистка хранилища", "Готовится", "Свободное место", "Дубли фото", "Большие файлы", "Старые загрузки", "Кэш приложений", "Удалить выбранное"],
        "ar": ["تنظيف التخزين", "قيد التحضير", "المساحة الحرة", "صور مكررة", "ملفات كبيرة", "تنزيلات قديمة", "ذاكرة التطبيقات", "حذف المحدد"],
        "hi": ["स्टोरेज सफाई", "तैयारी में", "खाली जगह", "डुप्लिकेट फोटो", "बड़ी फाइलें", "पुराने डाउनलोड", "ऐप कैश", "चुना हुआ हटाएं"],
        "id": ["Pembersihan penyimpanan", "Sedang disiapkan", "Ruang kosong", "Foto duplikat", "File besar", "Unduhan lama", "Cache aplikasi", "Hapus pilihan"],
        "vi": ["Dọn dẹp bộ nhớ", "Đang chuẩn bị", "Dung lượng trống", "Ảnh trùng", "Tệp lớn", "Tải xuống cũ", "Bộ nhớ đệm ứng dụng", "Xóa mục đã chọn"],
        "th": ["ล้างพื้นที่จัดเก็บ", "กำลังเตรียม", "พื้นที่ว่าง", "รูปซ้ำ", "ไฟล์ใหญ่", "ดาวน์โหลดเก่า", "แคชแอป", "ลบที่เลือก"],
        "tr": ["Depolama temizliği", "Hazırlanıyor", "Boş alan", "Yinelenen fotoğraflar", "Büyük dosyalar", "Eski indirmeler", "Uygulama önbelleği", "Seçileni sil"],
    ]
}
