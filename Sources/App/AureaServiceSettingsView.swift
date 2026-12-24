// AUREA Dive build 102: AIサービス設定 -- the one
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
             pill: "準備中") {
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
