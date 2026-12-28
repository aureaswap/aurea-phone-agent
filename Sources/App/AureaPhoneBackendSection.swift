// Build 121: real saved-items section for
// agentInbox / agentNotifications / schedule.
// Loads the signed-in user's own items from the
// Portal storage APIs, saves with explicit consent,
// and deletes items saved from this device (the
// list response carries no receipt, so receipts are
// kept on-device). Storage only: saving never starts
// execution. Menu items stay 準備中 until a signed-in
// real-device E2E passes.
import SwiftUI

struct AureaPhoneBackendSection: View {
    var kind: AureaPhoneBackend.Kind
    var emergencyStopped: Bool = false

    @State private var items: [AureaPhoneBackend.Item] = []
    @State private var statusLine: String? = nil
    @State private var loaded = false
    @State private var busy = false
    @State private var title = ""
    @State private var bodyText = ""
    @State private var consent = false
    @State private var receipts: [String: String] = [:]

    private var receiptsKey: String {
        "aurea-phone-backend-receipts"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(kind.sectionTitle)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            Text(AureaPhoneBackend.preparingNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            if let statusLine {
                Text(statusLine)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Aurea.gold)
            }
            if loaded && items.isEmpty
                && statusLine == nil {
                Text("保存済みは0件です。")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(item.title)
                            .font(.system(size: 15,
                                          weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity,
                                   alignment: .leading)
                        Text(AureaPhoneBackend
                                .stateLabel(item.state))
                            .font(.system(size: 11,
                                          weight: .bold))
                            .foregroundStyle(Aurea.gold)
                    }
                    if !item.body.isEmpty {
                        Text(item.body)
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.muted)
                    }
                    if receipts[AureaPhoneBackend
                        .receiptKey(kind: kind,
                                    title: item.title)] != nil {
                        Button("この端末から保存した分を削除する") {
                            Task { await delete(item) }
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Aurea.warn)
                        .frame(minHeight: 44)
                        .disabled(busy || emergencyStopped)
                    }
                }
                .padding(.vertical, 4)
            }
            TextField("タイトル（秘密情報は入れない）",
                      text: $title)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
                .accessibilityIdentifier(
                    "phone-backend-title-\(kind.rawValue)")
            TextField("内容（任意）", text: $bodyText,
                      axis: .vertical)
                .lineLimit(2...4)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
            Toggle(AureaPhoneBackend.consentLabel,
                   isOn: $consent)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
                .accessibilityIdentifier(
                    "phone-backend-consent-\(kind.rawValue)")
            HStack(spacing: 8) {
                Button(kind.addLabel) {
                    Task { await save() }
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Capsule().fill(Aurea.gold))
                .disabled(busy || emergencyStopped)
                Button("読み直す") {
                    Task { await load() }
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Capsule().fill(Aurea.navy))
                .overlay(Capsule().strokeBorder(
                    Aurea.line, lineWidth: 1))
                .disabled(busy)
            }
            if emergencyStopped {
                Text("緊急停止中です。保存・削除はしません。")
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.warn)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.line, lineWidth: 1))
        .task {
            receipts = AureaPhoneBackend.decodeReceipts(
                UserDefaults.standard.data(
                    forKey: receiptsKey))
            await load()
        }
    }

    private func load() async {
        busy = true
        let json = await AureaServerClient()
            .phoneBackendList(kind: kind)
        busy = false
        loaded = true
        if let error = AureaPhoneBackend.errorLine(json) {
            statusLine = error
            items = []
        } else {
            statusLine = nil
            items = AureaPhoneBackend.items(from: json)
        }
    }

    private func save() async {
        guard let body = AureaPhoneBackend.saveBody(
            kind: kind, title: title, body: bodyText,
            consent: consent) else {
            statusLine = consent
                ? "タイトルを入れてください。"
                : "保存には同意のチェックが必要です。"
            return
        }
        busy = true
        let json = await AureaServerClient()
            .phoneBackendSave(kind: kind, body: body)
        busy = false
        if let error = AureaPhoneBackend.errorLine(json) {
            statusLine = error
            return
        }
        if let receipt = json["receipt"] as? String,
           let savedTitle = body["title"] as? String {
            receipts[AureaPhoneBackend.receiptKey(
                kind: kind, title: savedTitle)] = receipt
            UserDefaults.standard.set(
                AureaPhoneBackend.encodeReceipts(receipts),
                forKey: receiptsKey)
        }
        title = ""
        bodyText = ""
        consent = false
        statusLine = "保存しました。"
        await load()
        if statusLine == nil {
            statusLine = "保存しました。"
        }
    }

    private func delete(
        _ item: AureaPhoneBackend.Item) async {
        let key = AureaPhoneBackend.receiptKey(
            kind: kind, title: item.title)
        guard let receipt = receipts[key] else { return }
        busy = true
        let json = await AureaServerClient()
            .phoneBackendDelete(kind: kind,
                                receipt: receipt)
        busy = false
        if let error = AureaPhoneBackend.errorLine(json) {
            statusLine = error
            return
        }
        receipts.removeValue(forKey: key)
        UserDefaults.standard.set(
            AureaPhoneBackend.encodeReceipts(receipts),
            forKey: receiptsKey)
        statusLine = "削除しました。"
        await load()
        if statusLine == nil {
            statusLine = "削除しました。"
        }
    }
}
