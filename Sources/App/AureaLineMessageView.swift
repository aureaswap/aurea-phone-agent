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
    @State private var linkCode = ""
    @State private var linkNote = ""
    @State private var lineLinked = false
    @State private var lineTurns: [String] = []

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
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
                    Text("アプリとつなぐ")
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Text("LINEで「連携」と送ると"
                        + "6桁のコードが届きます。"
                        + "ここに入れると、LINEの"
                        + "やり取りがこの画面にも"
                        + "出るようになります。"
                        + "つながなくてもLINE単体で"
                        + "AIと話せます。")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                    Text(lineLinked
                        ? "連携済みです"
                        : "まだ連携していません")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier(
                            "line-link-state")
                    HStack(spacing: 8) {
                        TextField("6桁コード",
                                  text: $linkCode)
                            .keyboardType(.numberPad)
                            .frame(minHeight: 48)
                            .padding(.horizontal, 12)
                            .background(
                                Theme.paper,
                                in: RoundedRectangle(
                                    cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(
                                    cornerRadius: 12)
                                    .strokeBorder(
                                        Theme.hairline))
                            .accessibilityIdentifier(
                                "line-link-code")
                        Button("連携する") {
                            Task { await linkLine() }
                        }
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .frame(minHeight: 48)
                        .padding(.horizontal, 16)
                        .background(
                            Color.green,
                            in: RoundedRectangle(
                                cornerRadius: 12))
                        .accessibilityIdentifier(
                            "line-link-submit")
                    }
                    if !linkNote.isEmpty {
                        Text(linkNote)
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                    if lineLinked {
                        Text("LINEのやり取り")
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        if lineTurns.isEmpty {
                            Text("まだやり取りが"
                                + "ありません。LINEで"
                                + "送るとここに出ます。")
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink2)
                        }
                        ForEach(Array(
                            lineTurns.enumerated()),
                            id: \.offset) { _, turn in
                            Text(turn)
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink)
                                .frame(
                                    maxWidth: .infinity,
                                    alignment: .leading)
                                .padding(10)
                                .background(
                                    Theme.paper,
                                    in: RoundedRectangle(
                                        cornerRadius: 12))
                        }
                        Button("やり取りを更新する") {
                            Task {
                                await loadLineHistory()
                            }
                        }
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity,
                               minHeight: 48)
                        .accessibilityIdentifier(
                            "line-history-refresh")
                    }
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
            .task {
                await checkLine()
                await loadLineHistory()
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func lineRequest(
        _ path: String, method: String,
        body: [String: Any]? = nil
    ) async -> [String: Any]? {
        guard let url = URL(string:
            "https://aureaswap.com" + path)
        else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 15
        let jwt = AureaKeychain.jwt
        if !jwt.isEmpty {
            request.setValue("Bearer \(jwt)",
                forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json",
                forHTTPHeaderField: "Content-Type")
            request.httpBody = try? JSONSerialization
                .data(withJSONObject: body)
        }
        do {
            let (data, _) = try await
                URLSession.shared.data(for: request)
            return try? JSONSerialization.jsonObject(
                with: data) as? [String: Any]
        } catch { return nil }
    }

    private func linkLine() async {
        let code = linkCode.trimmingCharacters(
            in: .whitespaces)
        guard code.count == 6 else {
            linkNote = "6桁のコードを入れてください"
            return
        }
        let obj = await lineRequest(
            "/api/line/link", method: "POST",
            body: ["code": code])
        if obj?["linked"] as? Bool == true {
            lineLinked = true
            linkNote = "連携できました"
            linkCode = ""
            await loadLineHistory()
        } else if obj?["error"] as? String
            == "not_signed_in" {
            linkNote = "先にアプリへサインイン"
                + "してください"
        } else {
            linkNote = "コードが合わないか、"
                + "期限が切れています。"
                + "LINEで「連携」と送り直して"
                + "ください"
        }
    }

    private func loadLineHistory() async {
        let obj = await lineRequest(
            "/api/line/history", method: "GET")
        lineLinked = obj?["linked"] as? Bool ?? false
        let turns = obj?["turns"] as? [[String: Any]]
            ?? []
        lineTurns = turns.map { turn in
            let who = (turn["role"] as? String)
                == "assistant" ? "AUREA" : "あなた"
            return who + "："
                + (turn["content"] as? String ?? "")
        }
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
