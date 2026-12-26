// アカウント一括作成・紐付けウィザード（準備中）
// in-app screen. Profile (表示名/希望ID/メール)
// is decided once, sites are picked from the
// connector catalog, and each site gets its own
// generated password saved only in the Keychain
// vault — never shown, never reused. 本人確認 /
// SMS / 画像認証 / 規約同意 stop at 本人待ち.
// Real account creation is not wired yet.
import SwiftUI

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
        [AureaBulkAccountWizard.SitePlan] = []

    private var profile: AureaBulkAccountWizard.Profile {
        AureaBulkAccountWizard.Profile(
            displayName: displayName,
            desiredId: desiredId, email: email)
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
        }
    }

    private var siteSection: some View {
        section("2. サイトを選ぶ") {
            Text("コネクタ一覧から選べます。一度に"
                 + "\(AureaBulkAccountWizard.maxSelect)件までです。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            field("サイトを探す", text: $query,
                  identifier: "bulk-account-search")
            let sites = AureaBulkAccountWizard
                .selectableSites(query: query)
            if sites.isEmpty {
                Text("見つかりませんでした。")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ForEach(sites) { site in
                Button {
                    toggle(site)
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName:
                            selected.contains(site.connectorId)
                                ? "checkmark.square.fill"
                                : "square")
                            .foregroundStyle(Aurea.gold)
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
        }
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
            ForEach(plans) { plan in
                VStack(alignment: .leading, spacing: 2) {
                    Text(plan.statusLine)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(plan.vaultSaved
                         ? "パスワードは保管庫に暗号文で保存済み（表示しません）"
                         : "パスワードはまだ保存していません")
                        .font(.system(size: 12))
                        .foregroundStyle(Aurea.muted)
                }
            }
            Button("順番に準備する（準備中）") { run() }
                .font(.system(size: 16, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityIdentifier("bulk-account-run")
        }
    }

    private func toggle(
        _ site: AureaBulkAccountWizard.SitePlan
    ) {
        if selected.contains(site.connectorId) {
            selected.remove(site.connectorId)
        } else if selected.count
                    >= AureaBulkAccountWizard.maxSelect {
            notice = "一度に選べるのは"
                + "\(AureaBulkAccountWizard.maxSelect)件までです。"
        } else {
            selected.insert(site.connectorId)
        }
    }

    private func run() {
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
        let chosen = AureaBulkAccountWizard
            .selectableSites(
                limit: AureaConnectCatalog.items.count)
            .filter { selected.contains($0.connectorId) }
        var passwords = chosen.map { _ in
            AureaBulkAccountWizard.generatePassword()
        }
        // No reuse, ever: regenerate on collision.
        while !AureaBulkAccountWizard.allUnique(passwords) {
            if let dup = passwords.indices.first(where: {
                i in passwords.filter {
                    $0 == passwords[i]
                }.count > 1
            }) {
                passwords[dup] = AureaBulkAccountWizard
                    .generatePassword()
            } else { break }
        }
        let vault = AureaKeychainVault()
        plans = zip(chosen, passwords).map { site, password in
            var plan = site
            plan.vaultSaved = vault.put(
                site: site.siteName,
                username: AureaBulkAccountWizard
                    .normalizeId(desiredId),
                secret: password)
            plan.status = .userWait
            return plan
        }
        notice = AureaBulkAccountWizard.gateNotice(gate)
            + "\n" + AureaBulkAccountWizard.progressLine(plans)
            + "\nパスワードは保管庫に暗号文で保存しました。"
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
