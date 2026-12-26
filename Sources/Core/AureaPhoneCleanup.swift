// スマホ容量クリーンアップ（準備中, 2026-12-26).
// One screen that shows real storage numbers and
// cleanup candidates, and deletes ONLY after the
// user confirms each batch. No automatic deletion.
//
// Honest OS limits (shown in-app, never hidden):
// - iOS: this app can measure total/free volume
//   space and its OWN caches/tmp, and clear only
//   its own caches after confirmation. It cannot
//   clear other apps' caches, and duplicate-photo /
//   large-file / old-download scanning needs the
//   user's Photos/Files permission — that scan is
//   準備中 until verified on a real device.
// - Deleted items cannot be restored from inside
//   the app; the warning is shown before every
//   confirmation.
// - Emergency stop blocks every deletion.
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
        + "このアプリからは消せません（設定アプリから各アプリごとに消します）。"
        + "重複写真・大きなファイル・古いダウンロードの走査は"
        + "写真／ファイルの許可が必要で、実機確認まで準備中です。"
        + "今すぐ実数で出せるのは、全体の容量・空き容量と"
        + "このアプリ自身のキャッシュです。"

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

    /// Sample candidates, labelled as samples in UI.
    /// Real scan results replace these after the
    /// permission scan is verified (準備中).
    static let sampleCandidates: [Candidate] = [
        Candidate(id: "sample-dup-1",
                  name: "サンプル写真（重複）",
                  category: .duplicatePhotos,
                  bytes: 4_200_000,
                  contentKey: "sample-photo"),
        Candidate(id: "sample-dup-2",
                  name: "サンプル写真（重複・余分）",
                  category: .duplicatePhotos,
                  bytes: 4_200_000,
                  contentKey: "sample-photo"),
        Candidate(id: "sample-large-1",
                  name: "サンプル動画ファイル",
                  category: .largeFiles,
                  bytes: 850_000_000),
        Candidate(id: "sample-dl-1",
                  name: "サンプル古いダウンロード",
                  category: .oldDownloads,
                  bytes: 120_000_000, ageDays: 180),
    ]
    static let sampleLabel =
        "候補はサンプル表示です。実走査は準備中で、"
        + "実在のファイルはまだ数えていません。"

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
