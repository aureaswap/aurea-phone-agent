// AUREA Dive build 82/84: コネクタ (connectors)
// screen; build 84 adds real brand logos (38).
// Reference layout (title, 探す/接続済み tabs, group
// headings, icon tile + name + desc + Connect /
// ✓ Connected / 準備中 button, search) rebuilt in
// AUREA navy + gold + green; no copied assets.
// Build 102: settings are in-app only (no web page
// route). Connected is an on-device record only:
// consent (+ the user's key in the secure field for
// key items, never stored) -> このスマホで有効化する.
// Preparing items stay disabled.
#if !LAB_PAD
import SwiftUI

struct AureaConnectView: View {
    var close: () -> Void
    @State private var tab = 0 // 0 探す / 1 接続済み
    @State private var query = ""
    @State private var connected: Set<String> = []
    @State private var selected: AureaConnectItem?

    private var groups:
        [(category: String, items: [AureaConnectItem])] {
        AureaConnectCatalog.grouped(
            query: query, connectedOnly: tab == 1,
            connected: connected)
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        VStack(spacing: 0) {
            header
            tabs
            searchField
            list
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("connect-screen")
        .onAppear { load() }
        .sheet(item: $selected) { item in
            AureaConnectDetailView(
                item: item,
                state: AureaConnectCatalog.rowState(
                    item, connected: connected),
                mark: { markConnected(item, $0) })
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "link")
                .font(.title2).foregroundStyle(Aurea.gold)
            VStack(alignment: .leading, spacing: 2) {
                Text(AureaConnectCatalog.title)
                    .font(.title3.bold())
                    .foregroundStyle(Theme.ink)
                Text(AureaConnectCatalog.countsLine)
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            Button("閉じる") { close() }
                .foregroundStyle(Theme.ink2)
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    private var tabs: some View {
        HStack(spacing: 8) {
            tabButton(AureaConnectCatalog.browseTab, 0)
            tabButton(
                AureaConnectCatalog.installedTab
                    + " (\(connected.count))", 1)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
    }

    private func tabButton(
        _ label: String, _ index: Int
    ) -> some View {
        Button(label) { tab = index }
            .font(.subheadline.bold())
            .frame(maxWidth: .infinity, minHeight: 40)
            .foregroundStyle(
                tab == index ? .black : Theme.ink2)
            .background(
                tab == index
                    ? Aurea.gold : Theme.surface,
                in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Theme.hairline))
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.ink2)
            TextField("サービス名で検索", text: $query)
                .font(.subheadline)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.ink2)
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 44)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Theme.hairline))
        .padding(.horizontal, 20)
        .padding(.bottom, 6)
    }

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if groups.isEmpty {
                    Text(tab == 1
                        ? "接続済みの記録はまだありません。"
                            + "「探す」から連携できます。"
                        : "見つかりませんでした。")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                        .padding(20)
                }
                ForEach(groups, id: \.category) { group in
                    Text(group.category)
                        .font(.subheadline.bold())
                        .foregroundStyle(Aurea.goldDeep)
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                        .padding(.bottom, 6)
                    ForEach(group.items) { item in
                        row(item)
                        Divider()
                            .overlay(Theme.hairline)
                            .padding(.leading, 84)
                    }
                }
                Text(AureaConnectCatalog.recordNotice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .padding(20)
            }
        }
    }

    private func row(_ item: AureaConnectItem) -> some View {
        let state = AureaConnectCatalog.rowState(
            item, connected: connected)
        return HStack(spacing: 12) {
            tile(item, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(item.desc)
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            stateButton(item, state)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture { selected = item }
        .accessibilityIdentifier("connect-row-\(item.id)")
    }

    private func tile(
        _ item: AureaConnectItem, size: CGFloat
    ) -> some View {
        AureaConnectTile(item: item, size: size)
    }

    @ViewBuilder
    private func stateButton(
        _ item: AureaConnectItem,
        _ state: AureaConnectRowState
    ) -> some View {
        switch state {
        case .available, .key:
            Button(state.buttonLabel) { selected = item }
                .font(.caption.bold())
                .foregroundStyle(.black)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(
                    Aurea.gold,
                    in: Capsule())
        case .connected:
            Button(state.buttonLabel) { selected = item }
                .font(.caption.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(Theme.signal, in: Capsule())
        case .preparing:
            Text(state.buttonLabel)
                .font(.caption.bold())
                .foregroundStyle(Theme.ink2)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(
                    Theme.surface, in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(Theme.hairline))
        }
    }

    private func load() {
        let raw = UserDefaults.standard.string(
            forKey: AureaConnectCatalog.storageKey) ?? ""
        connected = AureaConnectCatalog
            .decodeConnected(raw)
    }

    private func markConnected(
        _ item: AureaConnectItem, _ mark: Bool
    ) {
        connected = AureaConnectCatalog.updatedConnected(
            connected, item: item, mark: mark)
        UserDefaults.standard.set(
            AureaConnectCatalog
                .encodeConnected(connected),
            forKey: AureaConnectCatalog.storageKey)
    }
}

/// Detail sheet: できること, consent, in-app
/// enabling (key items: secure key field, never
/// stored). Disconnect removes the record.
private struct AureaConnectDetailView: View {
    let item: AureaConnectItem
    let state: AureaConnectRowState
    var mark: (Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var consent = false
    @State private var keyText = ""
    @State private var accounts:
        [AureaConnectAccount] = []
    @State private var selectedIDs:
        [String: String] = [:]
    @State private var newAccountName = ""
    @ObservedObject private var safety = AureaSafety.shared
    @State private var loginSite = ""
    @State private var loginID = ""
    @State private var loginPassword = ""
    @State private var loginConsent = false
    @State private var loginSaved = false

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    AureaConnectTile(item: item, size: 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        Text(item.category)
                            .font(.caption)
                            .foregroundStyle(Theme.ink2)
                    }
                    Spacer()
                }
                Text("できること")
                    .font(.subheadline.bold())
                    .foregroundStyle(Aurea.goldDeep)
                Text(item.desc)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
                Text(AureaConnectCatalog.recordNotice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                accountsSection
                idPasswordSection
                actions
                Button("閉じる") { dismiss() }
                    .frame(maxWidth: .infinity,
                           minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier(
            "connect-detail-\(item.id)")
        .onAppear { loadAccounts() }
    }

    private var myAccounts: [AureaConnectAccount] {
        AureaConnectAccounts.accounts(
            accounts, for: item.id)
    }

    private var chosenAccount:
        AureaConnectAccount? {
        AureaConnectAccounts.selected(
            accounts, serviceID: item.id,
            selectedIDs: selectedIDs)
    }

    /// Multiple accounts for this service: add a
    /// second / third account with a name, choose
    /// which one to use. Names only are recorded
    /// on this device; real wiring is preparing.
    private var accountsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(AureaConnectAccounts.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(Aurea.goldDeep)
                Text(AureaConnectAccounts
                        .preparingPill)
                    .font(.caption.bold())
                    .foregroundStyle(Aurea.goldDeep)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 24)
                    .overlay(
                        Capsule().strokeBorder(
                            Aurea.goldDeep))
            }
            Text(AureaConnectAccounts.lead)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            if myAccounts.isEmpty {
                Text(AureaConnectAccounts.emptyLabel)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(myAccounts) { account in
                HStack(spacing: 10) {
                    Text(account.name)
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    if chosenAccount?.id == account.id {
                        Text(AureaConnectAccounts
                                .usingLabel)
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                            .background(
                                Theme.signal,
                                in: Capsule())
                    } else {
                        Button(AureaConnectAccounts
                                .useLabel) {
                            choose(account)
                        }
                        .font(.caption.bold())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(
                            Aurea.gold, in: Capsule())
                    }
                    Button(AureaConnectAccounts
                            .removeLabel) {
                        remove(account)
                    }
                    .font(.caption.bold())
                    .foregroundStyle(Theme.stop)
                    .frame(minHeight: 36)
                }
            }
            HStack(spacing: 8) {
                Button(AureaConnectAccounts
                        .workLabel) {
                    newAccountName =
                        AureaConnectAccounts.workLabel
                }
                .font(.caption.bold())
                .frame(minHeight: 40)
                .padding(.horizontal, 12)
                .background(
                    Theme.surface, in: Capsule())
                .overlay(
                    Capsule().strokeBorder(
                        Theme.hairline))
                Button(AureaConnectAccounts
                        .personalLabel) {
                    newAccountName =
                        AureaConnectAccounts
                            .personalLabel
                }
                .font(.caption.bold())
                .frame(minHeight: 40)
                .padding(.horizontal, 12)
                .background(
                    Theme.surface, in: Capsule())
                .overlay(
                    Capsule().strokeBorder(
                        Theme.hairline))
            }
            TextField(
                AureaConnectAccounts.nameFieldLabel,
                text: $newAccountName)
                .font(.subheadline)
                .autocorrectionDisabled()
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(
                    Theme.surface,
                    in: RoundedRectangle(
                        cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Theme.hairline))
                .accessibilityIdentifier(
                    "connect-account-name")
            Button(AureaConnectAccounts.addLabel) {
                addAccount()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(.black)
            .background(
                Aurea.gold,
                in: RoundedRectangle(
                    cornerRadius: 10))
            .disabled(AureaConnectAccounts
                .cleanName(newAccountName) == nil)
            Text(AureaConnectAccounts.approvalLine(
                serviceName: item.name,
                account: chosenAccount,
                action: "送信"))
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
                .padding(12)
                .frame(maxWidth: .infinity,
                       alignment: .leading)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Aurea.goldDeep,
                                      lineWidth: 2))
            Text(AureaConnectAccounts.approvalNote)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            Text(AureaConnectAccounts.secretNotice)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
    }

    private func loadAccounts() {
        accounts = AureaConnectAccounts.decode(
            UserDefaults.standard.string(
                forKey: AureaConnectAccounts
                    .storageKey) ?? "")
        selectedIDs = AureaConnectAccounts
            .decodeSelected(
                UserDefaults.standard.string(
                    forKey: AureaConnectAccounts
                        .selectedKey) ?? "")
    }

    private func saveAccounts() {
        UserDefaults.standard.set(
            AureaConnectAccounts.encode(accounts),
            forKey: AureaConnectAccounts.storageKey)
        UserDefaults.standard.set(
            AureaConnectAccounts
                .encodeSelected(selectedIDs),
            forKey: AureaConnectAccounts.selectedKey)
    }

    private func addAccount() {
        let before = accounts.count
        accounts = AureaConnectAccounts.adding(
            accounts, serviceID: item.id,
            name: newAccountName,
            newID: UUID().uuidString)
        if accounts.count > before,
           let added = accounts.last {
            selectedIDs[item.id] = added.id
            newAccountName = ""
        }
        saveAccounts()
    }

    private func choose(
        _ account: AureaConnectAccount
    ) {
        selectedIDs[item.id] = account.id
        saveAccounts()
    }

    private func remove(
        _ account: AureaConnectAccount
    ) {
        accounts = AureaConnectAccounts.removing(
            accounts, id: account.id)
        if selectedIDs[item.id] == account.id {
            selectedIDs[item.id] =
                myAccounts.first?.id
        }
        saveAccounts()
    }


    /// ID + password linking form (2026-12-25):
    /// in addition to enabling on this phone, the
    /// user can register an ID and password here.
    /// The password is never stored in plain text:
    /// it goes to the iOS Keychain (this device
    /// only) via AureaKeychainVault, bound to the
    /// exact registrable domain entered. Sync, when
    /// enabled elsewhere, holds ciphertext only.
    /// Emergency stop disables the form entirely;
    /// saving needs explicit consent (approval).
    /// Saving does not mark the service connected:
    /// no login is attempted here.
    private var idPasswordSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("IDとパスワードで紐付け")
                .font(.subheadline.bold())
                .foregroundStyle(Aurea.goldDeep)
            Text("このスマホで有効化する形に加えて、"
                + "IDとパスワードを登録できます。"
                + "パスワードは平文で保存せず、この端末の"
                + "保管庫に暗号化して入れます。同期する"
                + "場合もサーバーは暗号文だけを預かります。"
                + "チャットには入力しないでください。")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            if safety.emergencyStopped {
                Text("緊急停止中のため入力できません。"
                    + "解除してから登録してください。")
                    .font(.footnote.bold())
                    .foregroundStyle(Theme.stop)
            }
            TextField(
                "公式サイト（https://…）",
                text: $loginSite)
                .font(.subheadline)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .keyboardType(.URL)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(
                    Theme.surface,
                    in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Theme.hairline))
                .disabled(safety.emergencyStopped)
                .accessibilityIdentifier("connect-login-site")
            TextField("ID（メールアドレス等）",
                      text: $loginID)
                .font(.subheadline)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(
                    Theme.surface,
                    in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Theme.hairline))
                .disabled(safety.emergencyStopped)
                .accessibilityIdentifier("connect-login-id")
            SecureField("パスワード",
                        text: $loginPassword)
                .font(.subheadline)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(
                    Theme.surface,
                    in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Theme.hairline))
                .disabled(safety.emergencyStopped)
                .accessibilityIdentifier(
                    "connect-login-password")
            if let domain = AureaVaultDomain
                .domain(ofURLString: loginSite) {
                Text("紐付け先ドメイン: \(domain)"
                    + "（完全一致した時だけ使います）")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            Toggle(isOn: $loginConsent) {
                Text("この端末の保管庫に暗号化して"
                    + "保存することに同意します。"
                    + "使う時は承認画面を出します。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink)
            }
            .tint(Theme.signal)
            .disabled(safety.emergencyStopped)
            Button("保管庫に保存する") {
                saveLogin()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(.white)
            .background(
                Theme.signal,
                in: RoundedRectangle(cornerRadius: 10))
            .disabled(!canSaveLogin)
            .opacity(canSaveLogin ? 1 : 0.45)
            if loginSaved {
                Text("保管庫に暗号化して保存しました。"
                    + "ログイン確認はまだ行っていません。")
                    .font(.footnote.bold())
                    .foregroundStyle(Theme.signal)
            }
        }
    }

    private var canSaveLogin: Bool {
        !safety.emergencyStopped && loginConsent
            && AureaVaultDomain.domain(
                ofURLString: loginSite) != nil
            && !loginID.trimmingCharacters(
                in: .whitespaces).isEmpty
            && !loginPassword.isEmpty
    }

    private func saveLogin() {
        guard canSaveLogin,
              let domain = AureaVaultDomain.domain(
                ofURLString: loginSite)
        else { return }
        let ok = AureaKeychainVault().put(
            site: domain,
            username: loginID.trimmingCharacters(
                in: .whitespaces),
            secret: loginPassword)
        loginPassword = ""
        loginSaved = ok
    }

    private var canEnable: Bool {
        AureaConnectCatalog.canEnableInApp(
            item, consent: consent,
            keyEntered: AureaConnectCatalog
                .keyLooksValid(keyText))
    }

    @ViewBuilder
    private var actions: some View {
        switch state {
        case .preparing:
            Text(AureaConnectCatalog.preparingNotice)
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink2)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(
                    Theme.surface,
                    in: RoundedRectangle(cornerRadius: 10))
        case .connected:
            Text(AureaConnectRowState.connected
                    .buttonLabel)
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(
                    Theme.signal,
                    in: RoundedRectangle(cornerRadius: 10))
            Button(AureaConnectCatalog.disconnectLabel) {
                mark(false)
                dismiss()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(Theme.stop)
        case .available, .key:
            if state == .key {
                Text(AureaConnectCatalog.keyNotice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                SecureField(
                    AureaConnectCatalog.keyFieldLabel,
                    text: $keyText)
                    .font(.subheadline)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 48)
                    .background(
                        Theme.surface,
                        in: RoundedRectangle(
                            cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(Theme.hairline))
                    .accessibilityIdentifier(
                        "connect-key-field")
            }
            Toggle(isOn: $consent) {
                Text(AureaConnectCatalog.consentText)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink)
            }
            .tint(Theme.signal)
            Button(AureaConnectCatalog.completeLabel) {
                keyText = ""
                mark(true)
                dismiss()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(.white)
            .background(
                Theme.signal,
                in: RoundedRectangle(cornerRadius: 10))
            .disabled(!canEnable)
            .opacity(canEnable ? 1 : 0.45)
            if !canEnable {
                Text(state == .key
                    ? "同意して、キーを安全な入力欄に"
                        + "入れてください。キーは"
                        + "保存されません。"
                    : "同意すると、このスマホの中で"
                        + "有効化できます。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        }
    }
}
#endif
