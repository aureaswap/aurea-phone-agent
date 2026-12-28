// AUREA Phone Agent instruction screen (added 2026-12-19, Apache-2.0
// fork modification). Type an instruction, AUREA judges each step on
// the server, the board taps/types. Approval defaults ON per category,
// uncensored defaults OFF, emergency stop is always on screen.
// Passwords are never auto-typed. Sign-in is optional while preparing:
// without it the start fee is not charged.
#if !LAB_PAD
import SwiftUI
import PhotosUI

/// Settings surface reached from the chat home's bottom nav / menu:
/// emergency stop, per-category approval, login and the run log.
/// Instructions are typed in the chat composer; approvals rise as the
/// bottom sheet on the chat home (same shared engine and gate).
struct AureaAgentView: View {
    @ObservedObject var session: PilotSession
    @ObservedObject var engine: AureaAgentEngine
    @ObservedObject private var safety = AureaSafety.shared
    @ObservedObject private var prefs = AureaPhonePreferences.shared
    @State private var speaker = ReplySpeaker()
    @State private var tokenInput = ""
    @State private var signedIn = AureaKeychain.signedIn
    @State private var confirmCategory: AureaApprovalCategory?
    @State private var confirmUncensored = false
    @State private var confirmClearHistory = false
    // Build 30: health link is a preparing toggle only; no
    // health data is read or sent.
    @State private var healthLinkOn = false
    // Build 63: password vault (preparing, default OFF). Secrets stay
    // in the Keychain; sync uploads ciphertext only.
    @AppStorage("vaultAutoSave") private var vaultAutoSave = false
    @AppStorage("vaultAutoFill") private var vaultAutoFill = false
    @AppStorage("vaultSync") private var vaultSync = false
    @State private var vaultSites: [AureaVaultEntryMeta] = []
    // Build 80: agent profile (name + image, on-device only).
    @ObservedObject private var profile =
        AureaAgentProfileStore.shared
    @State private var profileNameDraft = ""
    @State private var profileNotice = ""
    @State private var pickedProfilePhoto: PhotosPickerItem?
    // Kit-in-Dive (2026-12-28, preparing): last kit reply
    // shown under the kit section buttons.
    @State private var kitNotice = ""

    var body: some View {
        List {
            Section {
                HStack(spacing: 14) {
                    profileAvatar(size: 64)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(profile.name)
                            .font(.headline)
                            .accessibilityIdentifier(
                                "profile-current-name")
                        PhotosPicker(
                            selection: $pickedProfilePhoto,
                            matching: .images) {
                            Text("プロフィール画像を選ぶ")
                        }
                        .accessibilityIdentifier(
                            "profile-image-pick")
                        if profile.imageData != nil {
                            Button("画像を削除する",
                                   role: .destructive) {
                                profile.removeImage()
                                profileNotice =
                                    "プロフィール画像を削除しました。"
                            }
                            .accessibilityIdentifier(
                                "profile-image-remove")
                        }
                    }
                }
                TextField("エージェント名（既定: AUREA）",
                          text: $profileNameDraft)
                    .accessibilityIdentifier("profile-name-field")
                Text("\(profileNameDraft.count)/\(AureaAgentProfile.maxNameLength)文字")
                    .font(.caption).foregroundStyle(.secondary)
                HStack {
                    Button("名前を保存する") {
                        if let error = profile.saveName(
                            profileNameDraft) {
                            profileNotice = error.message
                        } else {
                            profileNameDraft = profile.name
                            profileNotice =
                                "名前を「\(profile.name)」に保存しました。"
                        }
                    }
                    .accessibilityIdentifier("profile-name-save")
                    Spacer()
                    Button("既定（AUREA）に戻す") {
                        profile.resetName()
                        profileNameDraft = profile.name
                        profileNotice =
                            "名前を既定のAUREAに戻しました。"
                    }
                    .disabled(profile.isDefaultName)
                    .accessibilityIdentifier("profile-name-reset")
                }
                if !profileNotice.isEmpty {
                    Text(profileNotice).font(.caption)
                        .accessibilityIdentifier(
                            "profile-notice")
                }
            } header: {
                Text("プロフィール（名前と画像）")
            } footer: {
                Text(AureaAgentProfile.storageNotice)
            }
            .onAppear { profileNameDraft = profile.name }
            .onChange(of: pickedProfilePhoto) { _, item in
                guard let item else { return }
                Task {
                    let data = try? await item
                        .loadTransferable(type: Data.self)
                    if let data,
                       let jpeg = Self.profileJPEG(from: data),
                       profile.saveImage(jpeg) {
                        profileNotice =
                            "プロフィール画像を保存しました。"
                    } else {
                        profileNotice =
                            "画像を受け取れませんでした。別の画像を選んでください。"
                    }
                    pickedProfilePhoto = nil
                }
            }

            Section {
                if safety.emergencyStopped {
                    Button("緊急停止を解除する") { safety.clearEmergencyStop() }
                        .buttonStyle(.borderedProminent).tint(Theme.signal)
                } else {
                    Button("緊急停止") { engine.emergencyStop() }
                        .buttonStyle(.borderedProminent).tint(Theme.stop)
                }
            } header: {
                Text(AureaSettingsCopy.emergencyHeader)
            } footer: {
                Text(AureaSettingsCopy.emergencyFooter)
                Text(AureaSettingsCopy.stateLine(
                    emergencyStopped: safety.emergencyStopped,
                    uncensoredOn: safety.uncensoredOn))
                    .accessibilityIdentifier("settings-state")
            }

            Section {
                ForEach(AureaApprovalCategory.allCases, id: \.self) { category in
                    Toggle("\(category.japaneseLabel)の前に承認する",
                           isOn: Binding(
                               get: { safety.approvalOn[category] == true },
                               set: { on in
                                   if on {
                                       safety.setApproval(category, on: true, userConfirmed: true)
                                   } else {
                                       confirmCategory = category
                                   }
                               }))
                }
                Toggle("無検閲モード", isOn: Binding(
                    get: { safety.uncensoredOn },
                    set: { on in
                        if on { confirmUncensored = true }
                        else { safety.setUncensored(false, userConfirmed: true) }
                    }))
            } header: {
                Text(AureaSettingsCopy.approvalHeader)
            } footer: {
                Text(AureaSettingsCopy.approvalFooter)
            }

            Section {
                // Offline / confidential mode
                // (2026-12-27, preparing): the toggle
                // is always reachable here; the chat
                // banner shows the live state. No
                // model package ships with the app.
                Toggle("機密モード（外部送信なし・準備中）",
                       isOn: $engine.confidentialMode)
                    .accessibilityIdentifier(
                        "settings-confidential-mode")
                Text(engine.offlineBanner
                    ?? "オンラインです。機密モードを入れると"
                    + "外部へ送信しません。")
                    .font(.footnote)
                    .accessibilityIdentifier(
                        "settings-offline-state")
                Text(AureaOfflineModelStore
                    .packageInstalled()
                    ? "AUREA AIモデル: 導入済み"
                        + "（実行は準備中）"
                    : AureaOfflineMode.modelMissingText)
                    .font(.footnote)
                    .accessibilityIdentifier(
                        "settings-offline-model")
                // Local AI endpoint (2026-12-27,
                // preparing): empty = 未接続・準備中.
                // Only loopback / home-LAN addresses
                // are accepted (AureaLocalAiClient);
                // saving an external URL never makes
                // it usable.
                TextField(
                    "ローカルAI接続先（例: "
                        + "http://192.168.1.10:11434）",
                    text: $engine.localAiUrl)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.footnote)
                    .accessibilityIdentifier(
                        "settings-local-ai-url")
                Text(AureaLocalAiClient.statusText(
                    engine.localAiUrl))
                    .font(.footnote)
                    .accessibilityIdentifier(
                        "settings-local-ai-state")
                Text(AureaOfflineMode.canDoText)
                    .font(.footnote)
                Text(AureaOfflineMode.cannotDoText)
                    .font(.footnote)
                Text("AUREA AIモデルの導入は、オンライン時に"
                    + "承認してからダウンロードし、"
                    + "検証（ハッシュ・サイズ・端末の"
                    + "メモリ）を通ったものだけを受け入れます"
                    + "（準備中）。")
                    .font(.footnote)
            } header: {
                Text("オフライン・機密モード（準備中）")
            }

            Section {
                // Kit-in-Dive (2026-12-28, preparing):
                // local kit + learning kit inside the app,
                // no download. Chat commands work too
                // (キット状態 / 間違い登録：… / AIテスト /
                // 作業パック / テンプレート).
                Text(engine.kitStatusText)
                    .font(.footnote)
                    .accessibilityIdentifier("settings-kit-state")
                Button(engine.kitState.learningOptIn
                    ? "学習協力を切る（現在ON・本文なし最小記録のみ）"
                    : "学習協力を入れる（既定OFF・準備中）") {
                    kitNotice = engine.runKitCommand(
                        engine.kitState.learningOptIn
                            ? "学習協力オフ" : "学習協力オン")
                        ?? ""
                }
                .accessibilityIdentifier("settings-kit-optin")
                Button("作業パックを端末内で試す（準備中）") {
                    kitNotice = engine.runKitCommand("作業パック")
                        ?? ""
                }
                .accessibilityIdentifier("settings-kit-workpack")
                Button("AIテスト（間違い再学習・準備中）") {
                    kitNotice = engine.runKitCommand("AIテスト")
                        ?? ""
                }
                .accessibilityIdentifier("settings-kit-quiz")
                if !kitNotice.isEmpty {
                    Text(kitNotice)
                        .font(.footnote)
                        .accessibilityIdentifier(
                            "settings-kit-notice")
                }
            } header: {
                Text("ローカルキット・学習キット（アプリ内・準備中）")
            }

            Section {
                // Build 64: display names only (no internal
                // ids); own voice is preparing and disabled.
                // Selecting a voice plays the short preview.
                ForEach(AureaVoicePersona.allCases,
                        id: \.self) { persona in
                    Button {
                        prefs.setVoicePersona(persona)
                        speaker.say(persona.selectedMessage)
                    } label: {
                        HStack {
                            Text(persona.detail)
                                .foregroundStyle(
                                    persona.isSelectable
                                        ? Theme.ink : Theme.ink2)
                            Spacer()
                            if prefs.voicePersona == persona {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Aurea.goldDeep)
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .disabled(!persona.isSelectable)
                    .accessibilityIdentifier(
                        "voice-\(persona.rawValue)")
                }
                Button("声を試す（\(prefs.voicePersona.label)）") {
                    speaker.say(prefs.voicePersona.selectedMessage)
                }
                .accessibilityIdentifier("voice-preview")
                Toggle("連続で聞く（会話モード・準備中）", isOn: Binding(
                    get: { prefs.conversationMode },
                    set: { prefs.setConversationMode($0) }))
                Text(AureaHistoryCopy.label(
                    count: prefs.history.count))
                    .accessibilityIdentifier("history-count")
                Button(AureaHistoryCopy.clearLabel,
                       role: .destructive) {
                    confirmClearHistory = true
                }
                .disabled(!AureaHistoryCopy.canClear(
                    count: prefs.history.count))
                .accessibilityIdentifier("history-clear")
            } header: {
                Text("声と会話（既定: 自然で人間らしい声・連続OFF）")
            } footer: {
                Text("会話履歴はこのiPhoneの中だけに保存され、秘密情報らしき文字は伏せてから保存します。連続で聞くは緊急停止・承認待ち・実行中には再開しません。")
            }

            Section {
                // Visible operation (2026-12-25,
                // preparing): speed of the in-app stage
                // only; gates and board speed unchanged.
                ForEach(AureaOperationSpeed.allCases,
                        id: \.self) { speed in
                    Button {
                        prefs.setOperationSpeed(speed)
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading,
                                   spacing: 2) {
                                Text(speed.label)
                                    .foregroundStyle(Theme.ink)
                                Text(speed.detail)
                                    .font(.caption)
                                    .foregroundStyle(Theme.ink2)
                            }
                            Spacer()
                            if prefs.operationSpeed == speed {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(
                                        Aurea.goldDeep)
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier(
                        "operation-speed-\(speed.rawValue)")
                }
            } header: {
                Text(AureaVisibleOperation.settingsHeader)
            } footer: {
                Text(AureaVisibleOperation.settingsFooter)
            }

            Section {
                Toggle("パスワード自動保存（準備中）", isOn: $vaultAutoSave)
                Toggle("パスワード自動入力（準備中）", isOn: $vaultAutoFill)
                Toggle("暗号化してサーバー同期（準備中）", isOn: $vaultSync)
                ForEach(vaultSites, id: \.site) { entry in
                    HStack {
                        Text(entry.site)
                        Spacer()
                        Button("削除", role: .destructive) {
                            _ = AureaKeychainVault().delete(
                                site: entry.site,
                                username: entry.username)
                            vaultSites =
                                AureaKeychainVault().listSites()
                        }
                    }
                }
                if vaultSites.isEmpty {
                    Text("保存済みサイトはありません")
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("パスワード保管庫（端末内保管・自動入力／同期は準備中）")
            } footer: {
                Text("既定はすべてOFFです。保存は許可した時だけ、保管はこのiPhoneの安全な保管庫のみ。同期は端末で暗号化した暗号文だけを送り、サイト名もサーバーには分かりません。自動入力は保存したドメインと完全一致した時だけ、緊急停止中は入力しません。\(AureaVaultCrypto.recoveryNoticeJA)")
            }
            .onAppear { vaultSites = AureaKeychainVault().listSites() }

            Section {
                Toggle("健康連動（準備中）", isOn: $healthLinkOn)
                    .disabled(true)
            } header: {
                Text("健康連動（準備中）")
            } footer: {
                Text("健康データの読み取り・送信はまだ行いません。")
            }

            Section {
                if signedIn {
                    Text("ログイン済み（開始時に0.01クレジット）")
                    Button("ログアウト", role: .destructive) {
                        AureaKeychain.jwt = ""
                        signedIn = false
                    }
                } else {
                    Text("未ログイン（課金なし）")
                    Link("aureaagent.com でログインする",
                         destination: URL(string: "https://aureaagent.com/signin")!)
                    SecureField("ログイン情報を貼り付け", text: $tokenInput)
                    Button("保存する") {
                        AureaKeychain.jwt = tokenInput
                        tokenInput = ""
                        signedIn = AureaKeychain.signedIn
                    }
                    .disabled(tokenInput.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            } header: {
                Text("ログイン")
            } footer: {
                Text("ログイン情報はこのiPhoneのKeychainにだけ保存され、表示・送信ログには出しません。")
            }

            Section {
                if engine.log.isEmpty {
                    Text("まだ実行していません").foregroundStyle(Theme.ink2)
                } else {
                    ForEach(Array(engine.log.compactMap(
                        AureaHumanLine.display).enumerated()),
                        id: \.offset) { _, line in
                        Text(line).font(Theme.mono)
                    }
                }
            } header: {
                Text("実行ログ")
            } footer: {
                Text(AureaPerfLog.summary(engine.perfLog))
                    .accessibilityIdentifier("perf-log-summary")
            }
        }
        .navigationTitle("承認と安全")
        .confirmationDialog(
            "承認をOFFにしますか？",
            isPresented: Binding(get: { confirmCategory != nil },
                                 set: { if !$0 { confirmCategory = nil } }),
            titleVisibility: .visible
        ) {
            Button("OFFにする", role: .destructive) {
                if let category = confirmCategory {
                    safety.setApproval(category, on: false, userConfirmed: true)
                }
                confirmCategory = nil
            }
            Button("キャンセル", role: .cancel) { confirmCategory = nil }
        } message: {
            Text("\(confirmCategory?.japaneseLabel ?? "")の操作が、確認なしで実行されるようになります。")
        }
        .confirmationDialog(
            AureaHistoryCopy.clearTitle,
            isPresented: $confirmClearHistory,
            titleVisibility: .visible
        ) {
            Button("消す", role: .destructive) {
                prefs.clearHistory()
                prefs.setPinnedText(nil)
            }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text(AureaHistoryCopy.clearMessage)
        }
        .confirmationDialog(
            "無検閲モードをONにしますか？",
            isPresented: $confirmUncensored, titleVisibility: .visible
        ) {
            Button("ONにする", role: .destructive) {
                safety.setUncensored(true, userConfirmed: true)
            }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("承認設定と緊急停止、パスワード入力の禁止はそのまま有効です。")
        }
    }
    @ViewBuilder
    private func profileAvatar(size: CGFloat) -> some View {
        if let data = profile.imageData,
           let ui = UIImage(data: data) {
            Image(uiImage: ui).resizable().scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
                .accessibilityIdentifier("profile-avatar")
        } else {
            Image(AureaBrandMark.faceImageName)
                .resizable().scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
                .accessibilityIdentifier("profile-avatar")
        }
    }

    /// Downscale to at most 512px and re-encode as JPEG so
    /// the on-device copy stays small.
    private static func profileJPEG(from data: Data)
        -> Data? {
        guard let image = UIImage(data: data) else {
            return nil
        }
        let maxSide: CGFloat = 512
        let longest = max(image.size.width, image.size.height)
        guard longest > maxSide else {
            return image.jpegData(compressionQuality: 0.85)
        }
        let scale = maxSide / longest
        let size = CGSize(width: image.size.width * scale,
                          height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.85)
    }

}
#endif
