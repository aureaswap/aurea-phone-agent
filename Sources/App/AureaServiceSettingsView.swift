// AUREA Dive build 103: AIサービス設定 -- the one
// in-app entrance for connectors, the password
// vault and the LINE remote (user order
// 2026-12-24: settings are inside the smartphone
// AI only; no web page is opened to configure
// anything). The LINE status probe is the only
// network call here (receiver API, charged 0).
#if !LAB_PAD
import SwiftUI

struct AureaServiceSettingsView: View {
    var close: () -> Void
    @ObservedObject private var safety =
        AureaSafety.shared
    @AppStorage(AureaServiceSettings.vaultAutoSaveKey)
    private var vaultAutoSave = false
    @AppStorage(AureaServiceSettings.vaultAutoFillKey)
    private var vaultAutoFill = false
    @State private var showConnectors = false
    @State private var lineState:
        AureaServiceSettings.LineState = .unknown
    @State private var lineChecking = false
    @State private var vaultEntries:
        [AureaVaultEntryMeta] = []
    @State private var vaultSite = ""
    @State private var vaultUsername = ""
    @State private var vaultSecret = ""
    @State private var vaultNotice = ""
    @State private var revealedSite: String?
    @State private var revealedSecret = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(AureaServiceSettings.title)
                        .font(.title3.bold())
                        .foregroundStyle(Theme.ink)
                    Text(AureaServiceSettings.lead)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                connectorsCard
                vaultCard
                lineCard
                Button("閉じる") { close() }
                    .frame(maxWidth: .infinity,
                           minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier(
            "ai-service-settings-sheet")
        .sheet(isPresented: $showConnectors) {
            AureaConnectView {
                showConnectors = false
            }
        }
    }

    private func card<Content: View>(
        icon: String, title: String, pill: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(Aurea.gold)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(pill)
                    .font(.caption.bold())
                    .foregroundStyle(Theme.ink2)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 28)
                    .background(
                        Theme.surface, in: Capsule())
                    .overlay(
                        Capsule().strokeBorder(
                            Theme.hairline))
                    .fixedSize()
            }
            content()
        }
        .padding(16)
        .background(
            Theme.surface,
            in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Theme.hairline))
    }

    private var connectorsCard: some View {
        card(icon: "link",
             title: AureaServiceSettings
                .connectorsTitle,
             pill: "利用可能") {
            Text(AureaServiceSettings.connectorsLine)
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
            Text(AureaServiceSettings
                    .connectorsNotice)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            Button("コネクタを設定する") {
                showConnectors = true
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(.black)
            .background(
                Aurea.gold,
                in: RoundedRectangle(cornerRadius: 10))
            .accessibilityIdentifier(
                "service-settings-connectors")
        }
    }

    private var vaultCard: some View {
        card(icon: "lock.shield",
             title: AureaServiceSettings.vaultTitle,
             pill: "端末内保管・同期は準備中") {
            Text(AureaServiceSettings
                    .vaultStatusLine(
                        autoSave: vaultAutoSave,
                        autoFill: vaultAutoFill))
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
            Text(AureaServiceSettings
                    .vaultPreparingNotice)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            Toggle(isOn: $vaultAutoSave) {
                Text(AureaServiceSettings
                        .vaultAutoSaveLabel)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
            }
            .tint(Theme.signal)
            Toggle(isOn: $vaultAutoFill) {
                Text(AureaServiceSettings
                        .vaultAutoFillLabel)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
            }
            .tint(Theme.signal)
            Toggle(isOn: .constant(false)) {
                Text(AureaServiceSettings
                        .vaultSyncLabel)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
            .disabled(true)
            Text(AureaServiceSettings
                    .vaultEmergencyNotice)
                .font(.footnote)
                .foregroundStyle(
                    safety.emergencyStopped
                        ? Theme.stop : Theme.ink2)
            Text(AureaVaultCrypto.recoveryNoticeJA)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            Text(AureaServiceSettings
                    .vaultCountLine(vaultEntries.count))
                .font(.footnote.bold())
                .foregroundStyle(Theme.ink)
            ForEach(vaultEntries, id: \.site) { entry in
                HStack(spacing: 8) {
                    Text(entry.username.isEmpty
                        ? entry.site
                        : entry.site + "（"
                            + entry.username + "）")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Button(revealedSite == entry.site
                        ? "隠す" : "表示") {
                        if revealedSite == entry.site {
                            revealedSite = nil
                            revealedSecret = ""
                        } else if !safety
                            .emergencyStopped {
                            revealedSecret =
                                AureaKeychainVault().get(
                                    site: entry.site,
                                    username:
                                        entry.username)
                                ?? ""
                            revealedSite = entry.site
                        } else {
                            vaultNotice =
                                "緊急停止中は表示しません。"
                        }
                    }
                    .disabled(safety.emergencyStopped)
                    Button("削除", role: .destructive) {
                        _ = AureaKeychainVault().delete(
                            site: entry.site,
                            username: entry.username)
                        if revealedSite == entry.site {
                            revealedSite = nil
                            revealedSecret = ""
                        }
                        vaultEntries =
                            AureaKeychainVault().listSites()
                    }
                }
                if revealedSite == entry.site {
                    Text(revealedSecret.isEmpty
                        ? "読み取れませんでした"
                        : revealedSecret)
                        .font(.footnote.monospaced())
                        .foregroundStyle(Theme.ink)
                        .textSelection(.enabled)
                }
            }
            TextField("サイト名（例: example.com）",
                      text: $vaultSite)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .frame(minHeight: 44)
            TextField("ID（任意）", text: $vaultUsername)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .frame(minHeight: 44)
            SecureField("パスワード", text: $vaultSecret)
                .frame(minHeight: 44)
            Button(AureaServiceSettings.vaultAddLabel) {
                addVaultEntry()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(.black)
            .background(
                Aurea.gold,
                in: RoundedRectangle(cornerRadius: 10))
            .disabled(safety.emergencyStopped)
            .accessibilityIdentifier(
                "service-settings-vault-add")
            if !vaultNotice.isEmpty {
                Text(vaultNotice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .onAppear {
            vaultEntries =
                AureaKeychainVault().listSites()
        }
    }

    /// Manual entry only, with the user's tap as consent.
    /// The secret goes straight to the Keychain and the
    /// field is cleared either way; nothing is sent out.
    private func addVaultEntry() {
        let site = vaultSite.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let username = vaultUsername
            .trimmingCharacters(
                in: .whitespacesAndNewlines)
        if let error = AureaServiceSettings
            .vaultEntryError(
                site: site, username: username,
                secret: vaultSecret,
                currentCount: vaultEntries.count,
                emergencyStopped:
                    safety.emergencyStopped) {
            vaultNotice = error
            vaultSecret = ""
            return
        }
        let ok = AureaKeychainVault().put(
            site: site, username: username,
            secret: vaultSecret)
        vaultSecret = ""
        if ok {
            vaultSite = ""
            vaultUsername = ""
            vaultEntries =
                AureaKeychainVault().listSites()
            vaultNotice =
                "端末内に保管しました。同期は準備中です。"
        } else {
            vaultNotice =
                "保管できませんでした。もう一度お試しください。"
        }
    }

    private var lineCard: some View {
        card(icon: "message",
             title: AureaServiceSettings.lineTitle,
             pill: lineState.label) {
            Text(AureaServiceSettings
                    .linePreparingNotice)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            Button(lineChecking
                ? "確認しています…"
                : AureaServiceSettings.lineCheckLabel) {
                Task { await checkLine() }
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(Theme.ink)
            .background(
                Theme.paper,
                in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Theme.hairline))
            .disabled(lineChecking)
            .accessibilityIdentifier(
                "service-settings-line-check")
        }
    }

    /// Receiver-API status probe only. Nothing is
    /// sent but the GET; no secret, no charge.
    private func checkLine() async {
        lineChecking = true
        defer { lineChecking = false }
        guard let url = URL(
            string: AureaServiceSettings.lineStatusURL)
        else {
            lineState = .unreachable
            return
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        do {
            let (data, response) = try await
                URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?
                .statusCode ?? 0
            lineState = AureaServiceSettings.lineState(
                httpStatus: status, body: data)
        } catch {
            lineState = .unreachable
        }
    }
}
#endif
