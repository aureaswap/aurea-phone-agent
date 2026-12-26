// AUREA Dive: 「LINEからメッセージ」 menu
// (2026-12-25). The official LINE account
// @328hbcdw is live: webhook verified and a real
// message round trip confirmed (status 200,
// configured / ingress ready). This sheet stays
// inside the app: link state, friend-add route,
// how sending from LINE works, and this phone's
// enable/disable choice. Execution from LINE is
// still preparing and approval-required.
#if !LAB_PAD
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct AureaLineMessageView: View {
    var close: () -> Void
    @Environment(\.openURL) private var openURL
    @AppStorage(AureaServiceSettings.lineEnabledKey)
    private var lineEnabled = false
    @State private var lineState:
        AureaServiceSettings.LineState = .unknown
    @State private var lineChecking = false
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading,
                       spacing: 14) {
                    HStack(spacing: 8) {
                        Image(systemName: "message.fill")
                            .foregroundStyle(.green)
                        Text(AureaServiceSettings
                                .lineMenuTitle)
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        Spacer()
                        Text(lineState.label)
                            .font(.caption.bold())
                            .foregroundStyle(Theme.ink2)
                    }
                    Text(AureaServiceSettings.lineLead)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                    Text(AureaServiceSettings
                            .lineAccountId)
                        .font(.title3.bold())
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier(
                            "line-account-id")
                    Text(AureaServiceSettings.lineHowTo)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                    Button {
                        if let url = URL(string:
                            AureaServiceSettings
                                .lineFriendURL) {
                            openURL(url)
                        }
                    } label: {
                        Text(AureaServiceSettings
                                .lineFriendLabel)
                            .frame(maxWidth: .infinity,
                                   minHeight: 48)
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .background(
                        Color.green,
                        in: RoundedRectangle(
                            cornerRadius: 12))
                    .accessibilityIdentifier(
                        "line-friend-add")
                    Button(copied
                        ? "コピーしました"
                        : AureaServiceSettings
                            .lineCopyIdLabel) {
                        #if canImport(UIKit)
                        UIPasteboard.general.string =
                            AureaServiceSettings
                                .lineAccountId
                        #endif
                        copied = true
                    }
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.ink)
                    .background(
                        Theme.paper,
                        in: RoundedRectangle(
                            cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: 12)
                            .strokeBorder(
                                Theme.hairline))
                    Toggle(AureaServiceSettings
                            .lineEnableLabel,
                           isOn: $lineEnabled)
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier(
                            "line-enabled-toggle")
                    Text(AureaServiceSettings
                            .lineEnabledLine(lineEnabled))
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                    Button(lineChecking
                        ? "確認しています…"
                        : AureaServiceSettings
                            .lineCheckLabel) {
                        Task { await checkLine() }
                    }
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.ink)
                    .background(
                        Theme.paper,
                        in: RoundedRectangle(
                            cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: 12)
                            .strokeBorder(
                                Theme.hairline))
                    .disabled(lineChecking)
                    .accessibilityIdentifier(
                        "line-status-check")
                    Text(AureaServiceSettings
                            .lineSafetyNotice)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                .padding(16)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle(AureaServiceSettings
                                .lineMenuTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(
                    placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .task { await checkLine() }
        }
        .presentationDetents([.medium, .large])
    }

    /// Receiver-API status probe only (charged 0).
    private func checkLine() async {
        lineChecking = true
        defer { lineChecking = false }
        guard let url = URL(string:
            AureaServiceSettings.lineStatusURL)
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
