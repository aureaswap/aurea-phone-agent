// 公式アプリ一覧と更新の入口 in-app (2026-12-26):
// official / approved apps only — no free third-party
// distribution. The only real catalog entry today is
// this app itself (AUREA Dive, installed version read
// from the bundle, never invented). Approved
// third-party apps are 0件; the one extra card is an
// explicit sample and cannot be installed. Update
// check compares the installed build with the latest
// known build recorded below; the distribution server
// is not connected yet, so real download / install /
// update stays 準備中. Install / update / review
// actions pass the approval gate first and do nothing
// during emergency stop. Review / signing / inspection
// entrance is shown; real intake stays 準備中.
// List + update check are real; distribution is not.
import Foundation

enum AureaOfficialAppStore {
    static let title = "公式アプリと更新（準備中）"
    static let preparing = "準備中"
    static let note =
        "公式・承認済みアプリだけを載せます。"
        + "第三者が自由に配布する形にはしません。"
        + "一覧と更新確認はこの画面でできます。"
        + "実配布・実インストールは準備中です。"
    static let officialTitle = "公式アプリ一覧"
    static let approvedTitle = "承認済みアプリ"
    static let approvedZeroLine =
        "承認済みアプリ: 0件（まだありません）"
    static let sampleName = "サンプル: 承認済みアプリの見本"
    static let sampleLine =
        "これは見本です。実在のアプリではなく、"
        + "インストールもできません。"
    static let updateTitle = "更新"
    static let checkLabel = "更新を確認"
    static let reviewTitle = "審査・署名・検査"
    static let reviewOpenLabel = "審査・検査の入口を開く"
    static let emergencyLine =
        "緊急停止中です。インストール・更新・申込の"
        + "操作はしません。"
    static let distributionPreparingLine =
        "配布サーバーは未接続です（準備中）。"
        + "実際のダウンロード・インストール・更新は"
        + "まだ行いません。"
    static let approvalAsk =
        "この操作を許可しますか？許可は1回限りで、"
        + "再利用できません。実配布は準備中のため、"
        + "許可しても今はインストールされません。"
    static let approvedButPreparingLine =
        "許可を受け付けました。実配布が始まったら、"
        + "ここから進めます（準備中）。"

    // Latest known builds from the real sources
    // (re-measured 2026-12-27): Android
    // app/build.gradle.kts versionCode 162 /
    // 0.1.158-preparing; iOS Config/Info.plist
    // CFBundleVersion 113 / 0.1. There is no
    // production version API yet, so the update
    // check compares against these recorded builds
    // only and never invents a newer one. Update
    // these when a newer build is actually produced.
    static let latestKnownAndroidBuild = 162
    static let latestKnownAndroidVersion =
        "0.1.158-preparing"
    static let latestKnownIosBuild = 113
    static let latestKnownIosVersion = "0.1"

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Official apps & updates", "Official apps",
               "Approved apps", "Updates",
               "Check for updates",
               "Review, signing & inspection",
               "Sample", "In preparation"],
        "ja": ["公式アプリと更新", "公式アプリ一覧",
               "承認済みアプリ", "更新", "更新を確認",
               "審査・署名・検査", "サンプル", "準備中"],
        "zh-cn": ["官方应用与更新", "官方应用列表",
                  "已批准应用", "更新", "检查更新",
                  "审核·签名·检查", "示例", "准备中"],
        "zh-tw": ["官方應用與更新", "官方應用列表",
                  "已核准應用", "更新", "檢查更新",
                  "審核·簽名·檢查", "範例", "準備中"],
        "ko": ["공식 앱과 업데이트", "공식 앱 목록",
               "승인된 앱", "업데이트", "업데이트 확인",
               "심사·서명·검사", "샘플", "준비 중"],
        "es": ["Apps oficiales y actualizaciones",
               "Apps oficiales", "Apps aprobadas",
               "Actualizaciones",
               "Buscar actualizaciones",
               "Revisión, firma e inspección",
               "Ejemplo", "En preparación"],
        "fr": ["Apps officielles et mises à jour",
               "Apps officielles", "Apps approuvées",
               "Mises à jour",
               "Vérifier les mises à jour",
               "Examen, signature et inspection",
               "Exemple", "En préparation"],
        "de": ["Offizielle Apps & Updates",
               "Offizielle Apps", "Genehmigte Apps",
               "Updates", "Nach Updates suchen",
               "Prüfung, Signatur & Inspektion",
               "Beispiel", "In Vorbereitung"],
        "pt": ["Apps oficiais e atualizações",
               "Apps oficiais", "Apps aprovados",
               "Atualizações", "Verificar atualizações",
               "Revisão, assinatura e inspeção",
               "Exemplo", "Em preparação"],
        "ru": ["Официальные приложения и обновления",
               "Официальные приложения",
               "Одобренные приложения", "Обновления",
               "Проверить обновления",
               "Проверка, подпись и инспекция",
               "Пример", "Готовится"],
        "ar": ["التطبيقات الرسمية والتحديثات",
               "التطبيقات الرسمية",
               "التطبيقات المعتمدة", "التحديثات",
               "التحقق من التحديثات",
               "المراجعة والتوقيع والفحص",
               "مثال", "قيد التحضير"],
        "hi": ["आधिकारिक ऐप और अपडेट", "आधिकारिक ऐप",
               "स्वीकृत ऐप", "अपडेट", "अपडेट जाँचें",
               "समीक्षा, हस्ताक्षर और निरीक्षण",
               "नमूना", "तैयारी में"],
        "id": ["Aplikasi resmi & pembaruan",
               "Aplikasi resmi",
               "Aplikasi yang disetujui", "Pembaruan",
               "Periksa pembaruan",
               "Peninjauan, tanda tangan & inspeksi",
               "Contoh", "Dalam persiapan"],
        "vi": ["Ứng dụng chính thức & cập nhật",
               "Ứng dụng chính thức",
               "Ứng dụng đã phê duyệt", "Cập nhật",
               "Kiểm tra cập nhật",
               "Xét duyệt, chữ ký & kiểm tra",
               "Mẫu", "Đang chuẩn bị"],
        "th": ["แอปทางการและอัปเดต", "แอปทางการ",
               "แอปที่อนุมัติแล้ว", "อัปเดต",
               "ตรวจสอบอัปเดต",
               "การตรวจ สัญญาลายเซ็น และการตรวจสอบ",
               "ตัวอย่าง", "กำลังเตรียม"],
        "tr": ["Resmi uygulamalar ve güncellemeler",
               "Resmi uygulamalar", "Onaylı uygulamalar",
               "Güncellemeler",
               "Güncellemeleri denetle",
               "İnceleme, imza ve denetim",
               "Örnek", "Hazırlanıyor"],
    ]

    // ---- Pure catalog / update logic (unit tested) ----

    struct CatalogEntry: Identifiable {
        let id: String
        let name: String
        let detail: String
        let installed: Bool
        let sample: Bool
    }

    /// Real official entries only. Today: this app.
    static func officialApps(
        versionName: String?, build: Int?
    ) -> [CatalogEntry] {
        [CatalogEntry(
            id: "aurea-dive",
            name: "AUREA Dive（このアプリ）",
            detail: "公式アプリ・購入者限定（準備中）。"
                + versionLine(
                    versionName: versionName, build: build),
            installed: true,
            sample: false)]
    }

    /// Approved third-party apps: none yet (0件).
    static let approvedApps: [CatalogEntry] = []

    static let sampleEntry = CatalogEntry(
        id: "sample-approved",
        name: sampleName,
        detail: sampleLine,
        installed: false,
        sample: true)

    static func versionLine(
        versionName: String?, build: Int?
    ) -> String {
        switch (versionName, build) {
        case let (name?, build?):
            return "現在のバージョン: \(name)"
                + "（ビルド \(build)）"
        case let (name?, nil):
            return "現在のバージョン: \(name)"
        case let (nil, build?):
            return "現在のビルド: \(build)"
        case (nil, nil):
            return "現在のバージョン: 読み取れませんでした"
        }
    }

    enum UpdateState {
        case updateAvailable, upToDate, newerThanKnown,
             unknown
    }

    static func updateState(
        currentBuild: Int?, latestKnownBuild: Int
    ) -> UpdateState {
        guard let currentBuild else { return .unknown }
        if currentBuild < latestKnownBuild {
            return .updateAvailable
        }
        if currentBuild == latestKnownBuild {
            return .upToDate
        }
        return .newerThanKnown
    }

    static func updateCheckLines(
        currentBuild: Int?,
        latestKnownBuild: Int,
        latestKnownVersion: String
    ) -> [String] {
        let head: String
        switch updateState(
            currentBuild: currentBuild,
            latestKnownBuild: latestKnownBuild) {
        case .updateAvailable:
            head = "新しいビルドがあります: "
                + "\(latestKnownVersion)"
                + "（ビルド \(latestKnownBuild)）"
        case .upToDate:
            head = "既知の最新ビルドです: "
                + "\(latestKnownVersion)"
                + "（ビルド \(latestKnownBuild)）"
        case .newerThanKnown:
            head = "既知より新しいビルドを使っています"
                + "（ビルド \(currentBuild ?? 0)）"
        case .unknown:
            head = "現在のビルドを読み取れませんでした"
        }
        return [head, distributionPreparingLine]
    }

    /// Chat summary with real counts only: official
    /// entries, approved third-party count, the
    /// installed version and the update state.
    static func chatSummaryLines(
        versionName: String?, build: Int?
    ) -> [String] {
        let official = officialApps(
            versionName: versionName, build: build)
        return [
            "公式アプリ: \(official.count)件"
                + "（\(official.first?.name ?? "")）",
            approvedZeroLine,
            versionLine(
                versionName: versionName, build: build),
        ] + updateCheckLines(
            currentBuild: build,
            latestKnownBuild: latestKnownIosBuild,
            latestKnownVersion: latestKnownIosVersion)
    }

    /// Emergency stop blocks install/update/intake.
    static func canOperate(
        emergencyStopped: Bool
    ) -> Bool {
        !emergencyStopped
    }

    /// Review / signing / inspection checklist.
    static let reviewChecklist: [String] = [
        "掲載は公式・承認済みだけ（自由配布なし）",
        "公式署名が一致したものだけ配布します",
        "審査: 権限・通信先・個人情報の扱いを確認",
        "検査: 緊急停止と承認ゲートに対応しているか確認",
        "実受付・実配布は準備中です",
    ]
}
