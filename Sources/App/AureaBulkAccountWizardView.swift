// アカウント一括作成・紐付けウィザード in-app
// screen (sequential route wired 2026-12-27).
// Profile (表示名/希望ID/メール) is decided once,
// sites are picked from the connector catalog,
// each site gets its own generated password saved
// only in the Keychain vault — never shown, never
// reused. Plans are then walked one at a time:
// copy fields / vault password (confirmed,
// expiring pasteboard), complete 本人確認 / SMS /
// 画像認証 / 規約同意 on the official page, mark
// 完了 / 失敗. Progress persists on-device.
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct AureaBulkAccountWizardView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil
    @State private var displayName: String =
        UserDefaults.standard.string(
            forKey: "bulk_account_display_name") ?? ""
    @State private var desiredId: String =
        UserDefaults.standard.string(
            forKey: "bulk_account_desired_id") ?? ""
    @State private var email: String =
        UserDefaults.standard.string(
            forKey: "bulk_account_email") ?? ""
    @State private var query: String = ""
    @State private var selected: Set<String> = []
    @State private var consent: Bool = false
    @State private var plans:
        [AureaBulkAccountWizard.SitePlan] =
        AureaBulkAccountWizard.decodePlans(
            UserDefaults.standard.string(
                forKey: "bulk_account_plans") ?? "")
    @State private var confirmCopyPassword = false
    /// Rows drawn at once (paging only — selection
    /// itself has no cap).
    @State private var displayLimit: Int = 60
    @State private var planDisplayLimit: Int = 100
    @State private var running: Bool = false
    @State private var processedCount: Int = 0
    // 2026-12-26: agent SMS number candidate.
    // In-memory only — never persisted here; the
    // saved value stays in the Keychain vault and
    // is filled only after explicit approval.
    @State private var phone: String = ""
    @State private var confirmUseSavedNumber = false
    @State private var savedNumberMasked: String? =
        AureaAgentSmsNumber.savedMasked()

    private var profile: AureaBulkAccountWizard.Profile {
        AureaBulkAccountWizard.Profile(
            displayName: displayName,
            desiredId: desiredId, email: email)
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
                        Text(AureaBulkAccountWizard.title)
                            .font(.system(size: 22,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(AureaBulkAccountWizard.preparing)
                            .font(.system(size: 12,
                                          weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Capsule()
                                .fill(Aurea.gold))
                    }
                    Text(AureaBulkAccountWizard.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaBulkAccountWizard.noReuseNote)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Aurea.gold)
                    Text(AureaBulkAccountWizard.sampleLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Aurea.gold)
                    if emergencyStopped {
                        Text("緊急停止中です。作成・紐付けは実行しません。")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.red)
                    }
                    profileSection
                    siteSection
                    runSection
                    currentSection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaBulkAccountWizard.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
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
                "このサイトのパスワードをコピーしますか？",
                isPresented: $confirmCopyPassword,
                titleVisibility: .visible) {
                Button("コピーする") { copyPassword() }
                Button("やめる", role: .cancel) {}
            } message: {
                Text("このサイト専用のパスワードだけを"
                     + "コピーします。画面には表示せず、"
                     + "約60秒でクリップボードから消えます。")
            }
            .confirmationDialog(
                "保存したエージェント番号（"
                    + (savedNumberMasked ?? "••••")
                    + "）を電話番号欄へ入れますか？",
                isPresented: $confirmUseSavedNumber,
                titleVisibility: .visible) {
                Button(AureaAgentSmsNumber.approveLabel) {
                    if let value = AureaAgentSmsNumber
                        .valueForForm(
                            approved: true,
                            saved: AureaAgentSmsNumber
                                .saved(),
                            emergencyStopped:
                                emergencyStopped) {
                        phone = value
                    } else {
                        notice = "緊急停止中か、保存した番号が"
                            + "ありません。入力しませんでした。"
                    }
                }
                Button("やめる", role: .cancel) {}
            }
        }
    }

    private var profileSection: some View {
        section("1. プロフィールを決める") {
            Text("パスワードの入力欄はありません。サイトごとに自動生成します。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            field("表示名", text: $displayName,
                  identifier: "bulk-account-name")
            field("希望ID（英小文字・数字・_、4〜20文字）",
                  text: $desiredId,
                  identifier: "bulk-account-id")
            field("メール", text: $email,
                  identifier: "bulk-account-email")
            field("電話番号（任意・SMS確認用）",
                  text: $phone,
                  identifier: "bulk-account-phone")
            if let savedNumberMasked,
               AureaAgentSmsNumber.canOffer(
                   saved: AureaAgentSmsNumber.saved(),
                   emergencyStopped: emergencyStopped) {
                Button(AureaAgentSmsNumber.useSavedLabel
                       + "（" + savedNumberMasked + "）") {
                    confirmUseSavedNumber = true
                }
                .font(.system(size: 15, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityIdentifier(
                    "bulk-account-use-saved-number")
            }
            Text(AureaAgentSmsNumber.smsCodeNote)
                .font(.system(size: 12))
                .foregroundStyle(Aurea.muted)
        }
    }

    private var siteSection: some View {
        section("2. サイトを選ぶ") {
            Text(AureaBulkAccountWizard.selectNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Text("選択中 \(selected.count)件（上限なし）")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Aurea.gold)
                .accessibilityIdentifier(
                    "bulk-account-selected-count")
            field("サイトを探す", text: $query,
                  identifier: "bulk-account-search")
                .onChange(of: query) { _, _ in
                    displayLimit = 60
                }
            let total = AureaBulkAccountWizard
                .selectableCount(query: query)
            let sites = AureaBulkAccountWizard
                .selectableSites(
                    query: query, limit: displayLimit)
            HStack(spacing: 10) {
                Button("表示中を全て選択") {
                    for site in sites {
                        selected.insert(site.connectorId)
                    }
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Aurea.gold)
                .accessibilityIdentifier(
                    "bulk-account-select-visible")
                Button("選択をクリア") { selected.removeAll() }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Aurea.muted)
                    .accessibilityIdentifier(
                        "bulk-account-clear-selection")
                Spacer()
            }
            if sites.isEmpty {
                Text("見つかりませんでした。")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ForEach(sites) { site in
                Button {
                    toggle(site)
                } label: {
                    HStack(alignment: .center, spacing: 10) {
                        Image(systemName:
                            selected.contains(site.connectorId)
                                ? "checkmark.square.fill"
                                : "square")
                            .foregroundStyle(Aurea.gold)
                        logoTile(site)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(site.siteName
                                 + "（" + site.category + "）")
                                .font(.system(size: 15,
                                              weight: .semibold))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                            Text("本人1点："
                                 + site.userSteps
                                    .map(\.rawValue)
                                    .joined(separator: "・"))
                                .font(.system(size: 12))
                                .foregroundStyle(Aurea.muted)
                                .multilineTextAlignment(.leading)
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
                    "bulk-account-site-" + site.connectorId)
            }
            if sites.count < total {
                Button("もっと表示（残り\(total - sites.count)件）") {
                    displayLimit += 60
                }
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Aurea.gold)
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityIdentifier(
                    "bulk-account-more-sites")
            }
        }
    }

    /// Real brand logo tile for the row (Gmail,
    /// Googleカレンダー, Googleドライブ, Telegram
    /// …: the same 277 bundled marks as the
    /// connector screen). Sites without a bundled
    /// logo get a category symbol tile inside
    /// AureaConnectTile — never a letter or emoji.
    @ViewBuilder
    private func logoTile(
        _ site: AureaBulkAccountWizard.SitePlan
    ) -> some View {
        #if !LAB_PAD
        if let item = AureaBulkAccountWizard
            .catalogById[site.connectorId] {
            AureaConnectTile(item: item, size: 44)
        } else {
            symbolTile
        }
        #else
        symbolTile
        #endif
    }

    private var symbolTile: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 11)
                .fill(Aurea.navy)
                .overlay(RoundedRectangle(cornerRadius: 11)
                    .strokeBorder(Aurea.gold.opacity(0.55)))
            Image(systemName: "link")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Aurea.gold)
        }
        .frame(width: 44, height: 44)
        .accessibilityHidden(true)
    }

    private var runSection: some View {
        section("3. 確認して始める") {
            Toggle(isOn: $consent) {
                Text("各サイトの規約の範囲で作り、本人確認・SMS・"
                     + "画像認証・規約同意は最後の画面で自分が行うことに同意します")
                    .font(.system(size: 14))
                    .foregroundStyle(.white)
            }
            .tint(Aurea.gold)
            .accessibilityIdentifier("bulk-account-consent")
            Text(AureaBulkAccountWizard.progressLine(plans))
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            if running {
                Text("キューで順番に準備中… "
                     + "\(processedCount)/\(plans.count)件")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Aurea.gold)
                    .accessibilityIdentifier(
                        "bulk-account-queue-progress")
            }
            ForEach(Array(plans.prefix(planDisplayLimit))) {
                plan in
                HStack(alignment: .center, spacing: 10) {
                    logoTile(plan)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(plan.statusLine)
                            .font(.system(size: 14,
                                          weight: .semibold))
                            .foregroundStyle(.white)
                        Text(plan.vaultSaved
                             ? "パスワードは保管庫に暗号文で保存済み（表示しません）"
                             : "パスワードはまだ保存していません")
                            .font(.system(size: 12))
                            .foregroundStyle(Aurea.muted)
                    }
                    Spacer()
                }
            }
            if plans.count > planDisplayLimit {
                Button("進捗をもっと表示（残り"
                       + "\(plans.count - planDisplayLimit)件）") {
                    planDisplayLimit += 100
                }
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Aurea.gold)
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityIdentifier(
                    "bulk-account-more-plans")
            }
            Button(running
                   ? "順番に準備中…"
                   : "順番に準備する") { run() }
                .font(.system(size: 16, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .disabled(running)
                .accessibilityIdentifier("bulk-account-run")
        }
    }

    private var currentSection: some View {
        section("4. 順番に作る") {
            Text(AureaBulkAccountWizard.currentLine(plans))
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Aurea.gold)
                .accessibilityIdentifier(
                    "bulk-account-current")
            if let current = AureaBulkAccountWizard
                .currentPlan(plans) {
                Text("公式登録画面を開き、表示名・希望ID・"
                     + "メール・このサイト専用パスワードを"
                     + "貼り付けてください。本人確認・SMS・"
                     + "画像認証・規約同意は公式画面で"
                     + "本人が行います。")
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.muted)
                Button("公式登録画面を探す（Web検索）") {
                    if emergencyStopped {
                        notice = AureaBulkAccountWizard
                            .gateNotice(
                                .blockedEmergencyStop)
                    } else if let url =
                        AureaBulkAccountWizard
                            .officialSearchURL(
                                siteName:
                                    current.siteName) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.system(size: 16, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityIdentifier(
                    "bulk-account-open-official")
                ForEach(
                    AureaBulkAccountWizard
                        .copyFields(profile)) { field in
                    Button(field.label + "をコピー") {
                        if field.value.isEmpty {
                            notice = field.label
                                + "が入力されていません。"
                        } else {
                            UIPasteboard.general.string =
                                field.value
                            notice = field.label
                                + "をコピーしました。"
                                + "公式画面に貼り付けて"
                                + "ください。"
                        }
                    }
                    .font(.system(size: 15, weight: .bold))
                    .frame(
                        maxWidth: .infinity, minHeight: 48)
                    .accessibilityIdentifier(
                        "bulk-account-copy-" + field.label)
                }
                Text(AureaBulkAccountWizard
                    .passwordCopyNote)
                    .font(.system(size: 12))
                    .foregroundStyle(Aurea.muted)
                Button("このサイトのパスワードをコピー（確認あり）") {
                    if emergencyStopped {
                        notice = AureaBulkAccountWizard
                            .gateNotice(
                                .blockedEmergencyStop)
                    } else if !current.vaultSaved {
                        notice = "このサイトのパスワードは"
                            + "保管庫に保存されていません。"
                    } else {
                        confirmCopyPassword = true
                    }
                }
                .font(.system(size: 15, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityIdentifier(
                    "bulk-account-copy-password")
                Button("作成できた（完了にする）") {
                    mark(current, .done)
                }
                .font(.system(size: 16, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityIdentifier(
                    "bulk-account-mark-done")
                Button("作成できなかった（失敗にする）") {
                    mark(current, .failed)
                }
                .font(.system(size: 15, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityIdentifier(
                    "bulk-account-mark-failed")
            } else {
                Text(plans.isEmpty
                     ? "サイトを選んで「順番に準備する」を"
                       + "押すと、ここにいま作る1件が出ます。"
                     : "本人待ちは終わりました。失敗した分は"
                       + "再挑戦できます。")
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.muted)
                ForEach(plans.filter {
                    $0.status == .failed
                }) { plan in
                    Button(plan.siteName
                           + "をもう一度本人待ちにする") {
                        mark(plan, .userWait)
                    }
                    .font(.system(size: 15, weight: .bold))
                    .frame(
                        maxWidth: .infinity, minHeight: 48)
                    .accessibilityIdentifier(
                        "bulk-account-retry-"
                        + plan.connectorId)
                }
            }
        }
    }

    private func persistPlans() {
        UserDefaults.standard.set(
            AureaBulkAccountWizard.encodePlans(plans),
            forKey: "bulk_account_plans")
    }

    private func mark(
        _ plan: AureaBulkAccountWizard.SitePlan,
        _ next: AureaBulkAccountWizard.Status
    ) {
        if emergencyStopped {
            notice = AureaBulkAccountWizard
                .gateNotice(.blockedEmergencyStop)
            return
        }
        plans = AureaBulkAccountWizard.markStatus(
            plans, connectorId: plan.connectorId,
            next: next)
        persistPlans()
        if next == .done {
            notice = plan.siteName + "を完了にしました。\n"
                + AureaBulkAccountWizard
                    .progressLine(plans)
        }
    }

    private func copyPassword() {
        guard let current = AureaBulkAccountWizard
            .currentPlan(plans) else { return }
        if emergencyStopped {
            notice = AureaBulkAccountWizard
                .gateNotice(.blockedEmergencyStop)
            return
        }
        let username = AureaBulkAccountWizard
            .normalizeId(desiredId)
        guard let secret = AureaKeychainVault().get(
            site: current.siteName, username: username)
        else {
            notice = "保管庫にこのサイトのパスワードが"
                + "見つかりませんでした。"
            return
        }
        // Local-only, expiring pasteboard item.
        UIPasteboard.general.setItems(
            [[UTType.utf8PlainText.identifier: secret]],
            options: [
                .localOnly: true,
                .expirationDate:
                    Date().addingTimeInterval(60),
            ])
        notice = "パスワードをコピーしました。"
            + "公式画面に貼り付けてください"
            + "（約60秒で消えます）。"
    }

    private func toggle(
        _ site: AureaBulkAccountWizard.SitePlan
    ) {
        // No cap: any number of sites may be selected.
        if selected.contains(site.connectorId) {
            selected.remove(site.connectorId)
        } else {
            selected.insert(site.connectorId)
        }
    }

    private func run() {
        guard !running else { return }
        let gate = AureaBulkAccountWizard.gate(
            profile: profile,
            selectedCount: selected.count,
            consent: consent,
            emergencyStopped: emergencyStopped)
        guard gate == .readyPreparing else {
            if case .ng(let reason) =
                AureaBulkAccountWizard
                    .validateProfile(profile) {
                notice = reason
            } else {
                notice = AureaBulkAccountWizard
                    .gateNotice(gate)
            }
            return
        }
        UserDefaults.standard.set(
            displayName.trimmingCharacters(
                in: .whitespaces),
            forKey: "bulk_account_display_name")
        UserDefaults.standard.set(
            AureaBulkAccountWizard.normalizeId(desiredId),
            forKey: "bulk_account_desired_id")
        UserDefaults.standard.set(
            email.trimmingCharacters(in: .whitespaces),
            forKey: "bulk_account_email")
        // Queue: any number of sites, prepared one
        // by one in small batches. Between batches
        // the UI redraws progress, so even selecting
        // the whole catalog never freezes the screen.
        let chosen = AureaBulkAccountWizard
            .selectableSites()
            .filter { selected.contains($0.connectorId) }
        plans = chosen
        planDisplayLimit = 100
        processedCount = 0
        running = true
        let username = AureaBulkAccountWizard
            .normalizeId(desiredId)
        Task { @MainActor in
            let vault = AureaKeychainVault()
            var usedPasswords: Set<String> = []
            var stopped = false
            for batch in AureaBulkAccountWizard
                .queueBatches(count: plans.count) {
                // Live check each batch: emergency
                // stop pressed mid-queue halts the rest.
                if emergencyStopped
                    || AureaSafety.shared.emergencyStopped {
                    stopped = true
                    for i in batch.lowerBound..<plans.count {
                        plans[i].status = .stopped
                    }
                    break
                }
                for i in batch {
                    // No reuse, ever: regenerate on
                    // collision with an earlier site.
                    var password = AureaBulkAccountWizard
                        .generatePassword()
                    while usedPasswords.contains(password) {
                        password = AureaBulkAccountWizard
                            .generatePassword()
                    }
                    usedPasswords.insert(password)
                    plans[i].vaultSaved = vault.put(
                        site: plans[i].siteName,
                        username: username,
                        secret: password)
                    plans[i].status = .userWait
                }
                processedCount = batch.upperBound
                await Task.yield()
            }
            running = false
            persistPlans()
            notice = (stopped
                ? "緊急停止中のため、残りは停止しました。"
                : AureaBulkAccountWizard.gateNotice(gate))
                + "\n"
                + AureaBulkAccountWizard.progressLine(plans)
                + "\nパスワードは保管庫に暗号文で保存しました。"
        }
    }

    private func field(
        _ hint: String, text: Binding<String>,
        identifier: String
    ) -> some View {
        TextField(hint, text: text)
            .font(.system(size: 16))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.06)))
            .accessibilityIdentifier(identifier)
    }

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Color(red: 0x14 / 255, green: 0x1B / 255,
                        blue: 0x33 / 255)))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(
                Color(red: 0x39 / 255, green: 0x41 / 255,
                      blue: 0x5F / 255), lineWidth: 1))
    }
}
