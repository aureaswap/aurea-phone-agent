// ユーザーID・電話番号検索 (preparing) in-app screen.
// Real wiring is not connected: real users are 0,
// shown people are labelled サンプル, ID uniqueness
// is not checked, and no request is sent. Phone
// search is opt-in and OFF by default; the number
// itself is never shown or stored.
import SwiftUI

struct AureaUserIdSearchView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil
    @State private var ownId: String =
        UserDefaults.standard.string(
            forKey: "aurea_user_id_own") ?? ""
    @State private var ownInput = ""
    @State private var idQuery = ""
    @State private var idResults:
        [AureaUserIdSearch.Person] = []
    @State private var idMessage: String? = nil
    @State private var phoneInput = ""
    @State private var phoneMessage: String? = nil
    @State private var unifiedQuery = ""
    @State private var unifiedMessage: String? = nil
    @State private var foundHandle = ""
    @State private var foundVia = "id"
    @State private var domainInput = ""
    @State private var localInput = ""
    @State private var domainMessage: String? = nil
    @State private var requested: Set<String> = Set(
        UserDefaults.standard.stringArray(
            forKey: "aurea_user_id_requested") ?? [])
    @State private var blocked: Set<String> = Set(
        UserDefaults.standard.stringArray(
            forKey: "aurea_user_id_blocked") ?? [])
    @State private var phoneOptIn: Bool =
        UserDefaults.standard.object(
            forKey: "aurea_user_id_phone_opt_in")
            as? Bool ?? false
    @State private var strangerLimit: Bool =
        UserDefaults.standard.object(
            forKey: "aurea_user_id_stranger_limit")
            as? Bool ?? true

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
                        Text(AureaUserIdSearch.title)
                            .font(.system(size: 22,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    Text(AureaUserIdSearch.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaUserIdSearch.sampleLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Aurea.gold)

                    ownSection
                    unifiedSection
                    idSection
                    phoneSection
                    domainSection
                    safetySection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaUserIdSearch.title)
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

    private var ownSection: some View {
        section("自分のユーザーID") {
            Text(ownId.isEmpty
                ? "まだ決めていません。下で自分のIDを決められます（ログインが必要です）"
                : "@" + ownId)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Aurea.gold)
            field("ユーザーID（英数字と_、4〜20文字）",
                  text: $ownInput)
            Text(AureaUserIdSearch.changeNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Button("ユーザーIDを決める") {
                setOwnId()
            }
            .frame(minHeight: 48)
        }
    }

    private func setOwnId() {
        let error = AureaUserIdSearch.validateUserId(ownInput)
        let today = Int(Date().timeIntervalSince1970 / 86_400)
        let last = UserDefaults.standard.integer(
            forKey: "aurea_user_id_changed_day")
        let same = AureaUserIdSearch.normalizeId(ownInput)
            == ownId
        let gate = AureaUserIdSearch.setIdGate(
            valid: error == nil,
            changeAllowed: same || ownId.isEmpty
                || AureaUserIdSearch.canChangeId(
                    lastChangedEpochDay: last,
                    todayEpochDay: today),
            emergencyStopped: emergencyStopped)
        if gate != .readyPreparing {
            var msg = error
                ?? AureaUserIdSearch.gateNotice(gate)
            if gate == .blockedChangeTooSoon {
                msg += "あと約"
                    + String(AureaUserIdSearch.daysUntilChange(
                        lastChangedEpochDay: last,
                        todayEpochDay: today)) + "日です。"
            }
            notice = msg
            return
        }
        // 2026-12-28: profile_set でサーバーへ登録
        // （重複・変更間隔はサーバー判定）。
        let wanted = AureaUserIdSearch.normalizeId(ownInput)
        Task {
            let reply = await AureaServerClient().diveSocial(
                ["action": "profile_set", "handle": wanted])
            switch reply["error"] as? String {
            case nil:
                ownId = wanted
                UserDefaults.standard.set(
                    ownId, forKey: "aurea_user_id_own")
                UserDefaults.standard.set(
                    today, forKey: "aurea_user_id_changed_day")
                notice = "@" + ownId
                    + " で友達に探してもらえます。"
                    + AureaUserIdSearch.changeNote
            case "handle_taken":
                notice = "そのIDは既に使われています。"
                    + "別のIDにしてください。"
            case "handle_change_too_soon":
                notice = "IDの変更は月1回までです。"
            case "not_signed_in":
                notice = "ログインが必要です。"
                    + "サインインしてからIDを決めてください。"
            default:
                notice = "登録できませんでした。"
                    + "時間をおいて試してください。"
            }
        }
    }

    private var idSection: some View {
        section("IDで検索") {
            Text("相手のユーザーIDを正確に入力してください。"
                + "実在のユーザーは0件で、見つかるのはサンプルだけです。"
                + "試しに sample_user_a と入れてみてください。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            field("ユーザーID（例: sample_user_a）",
                  text: $idQuery)
            Button("IDで検索する") { searchId() }
                .frame(minHeight: 48)
            if let idMessage {
                Text(idMessage)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ForEach(idResults) { person in
                personRow(person)
            }
        }
    }

    private func searchId() {
        idResults = []
        if let error = AureaUserIdSearch.validateUserId(idQuery) {
            idMessage = error
            return
        }
        if !ownId.isEmpty
            && AureaUserIdSearch.normalizeId(idQuery) == ownId {
            idMessage = "自分のユーザーIDです。自分自身には申請できません。"
            return
        }
        idResults = AureaUserIdSearch.searchById(
            people: AureaUserIdSearch.samplePeople,
            rawQuery: idQuery)
        idMessage = idResults.isEmpty
            ? "見つかりませんでした。実在のユーザーはまだ0件です（準備中）。"
            : nil
    }

    private var phoneSection: some View {
        section("電話番号で検索") {
            Text(AureaUserIdSearch.phoneNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            field("電話番号（表示・保存はしません）",
                  text: $phoneInput)
                .keyboardType(.phonePad)
            Button("電話番号で検索する（準備中）") {
                searchPhone()
            }
            .frame(minHeight: 48)
            if let phoneMessage {
                Text(phoneMessage)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
        }
    }

    private func searchPhone() {
        let error = AureaUserIdSearch.validatePhone(phoneInput)
        // 入力した番号は画面にも記録にも残さない。
        phoneInput = ""
        if let error {
            phoneMessage = error
            return
        }
        if emergencyStopped {
            phoneMessage = AureaUserIdSearch.gateNotice(
                .blockedEmergencyStop)
            return
        }
        // サンプルは番号を保持しないため一致判定はしない。
        let found = AureaUserIdSearch.searchByPhoneHash(
            people: AureaUserIdSearch.samplePeople,
            phoneHash: "")
        phoneMessage = "見つかりませんでした（"
            + String(found.count) + "件）。"
            + "実在のユーザーはまだ0件で、サンプルは電話番号を保持しません。"
            + "実配線後は、電話番号検索をONにした人だけが対象になります（準備中）。"
    }

    private func personRow(
        _ person: AureaUserIdSearch.Person
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(person.displayName
                    + (blocked.contains(person.userId)
                        ? "（ブロック中）" : ""))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text(requested.contains(person.userId)
                    ? "申請済み" : AureaUserIdSearch.preparing)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Aurea.gold))
            }
            Text("@" + person.userId
                + (person.sample ? "／サンプル" : "")
                + "／電話番号検索"
                + (person.phoneSearchOptIn ? "ON" : "OFF"))
                .font(.system(size: 13))
                .foregroundStyle(Aurea.gold)
            HStack(spacing: 6) {
                chip("友達追加を申請（準備中）") {
                    requestFriend(person)
                }
                chip("通報") {
                    notice = "理由: "
                        + AureaUserIdSearch.reportReasons
                            .joined(separator: "／")
                        + "。実配線が終わるまで通報は送信しません。"
                }
                chip(blocked.contains(person.userId)
                    ? "ブロック解除" : "ブロック") {
                    if blocked.contains(person.userId) {
                        blocked.remove(person.userId)
                    } else {
                        blocked.insert(person.userId)
                    }
                    UserDefaults.standard.set(
                        Array(blocked),
                        forKey: "aurea_user_id_blocked")
                    notice = "この端末内で"
                        + (blocked.contains(person.userId)
                            ? "ブロックしました。"
                            : "ブロックを解除しました。")
                }
            }
        }
        .padding(.vertical, 6)
    }

    private func requestFriend(
        _ person: AureaUserIdSearch.Person
    ) {
        let gate = AureaUserIdSearch.requestGate(
            target: person, ownUserId: ownId,
            blocked: blocked, requested: requested,
            emergencyStopped: emergencyStopped)
        if gate == .readyPreparing {
            requested.insert(person.userId)
            UserDefaults.standard.set(
                Array(requested),
                forKey: "aurea_user_id_requested")
            notice = person.displayName
                + " への申請をこの端末内に記録しました。"
                + "実配線が終わるまで送信はしません。"
                + "知らない人からの連絡制限がONの相手には"
                + "届かない場合があります。"
        } else {
            notice = AureaUserIdSearch.gateNotice(gate)
        }
    }


    /// 2026-12-27: ID・電話番号・メールで探す（完全一致）。
    /// Museメール / AUREAエージェントメール / 所有確認済み
    /// 自分のドメインのメールも同じ検索。実配線は
    /// /api/dive-social（準備中はサーバーがそう返す）。
    private var unifiedSection: some View {
        section(AureaUserIdSearch.searchTitle) {
            Text(AureaUserIdSearch.emailNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            field("ID・電話番号・メールアドレス",
                  text: $unifiedQuery)
                .keyboardType(.emailAddress)
            Button("完全一致で探す") {
                Task { await searchUnified() }
            }
            .frame(minHeight: 48)
            if let unifiedMessage {
                Text(unifiedMessage)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            if !foundHandle.isEmpty {
                Button("@" + foundHandle
                    + " に友達追加を申請") {
                    Task { await requestFound() }
                }
                .frame(minHeight: 48)
            }
        }
    }

    private func searchUnified() async {
        foundHandle = ""
        let kind = AureaUserIdSearch.classifyQuery(unifiedQuery)
        if kind == .invalid {
            unifiedMessage = "ID・電話番号・メールアドレスの"
                + "どれかで、正確に入力してください。"
            return
        }
        if emergencyStopped {
            unifiedMessage = AureaUserIdSearch.gateNotice(
                .blockedEmergencyStop)
            return
        }
        let reply = await AureaServerClient().diveSocial(
            ["action": "search", "query": unifiedQuery])
        if reply["found"] as? Bool == true,
           let person = reply["person"] as? [String: Any],
           let handle = person["handle"] as? String {
            foundHandle = handle
            foundVia = reply["via"] as? String ?? kind.via
            let name = person["display_name"] as? String ?? ""
            unifiedMessage = "見つかりました: "
                + (name.isEmpty ? "@" + handle
                   : name + "（@" + handle + "）")
        } else if reply["error"] as? String
            == "dive_social_preparing" {
            unifiedMessage = "実配線は準備中です。"
                + "実在のユーザーはまだ検索できません。"
        } else if reply["error"] as? String
            == "not_signed_in" {
            unifiedMessage = "検索にはログインが必要です。"
        } else if reply["error"] as? String
            == "search_rate_limited" {
            unifiedMessage = "検索は1時間に20回までです。"
                + "少し待ってください。"
        } else {
            unifiedMessage = "見つかりませんでした。"
                + "完全一致のみで、一覧表示はしません。"
        }
    }

    private func requestFound() async {
        let reply = await AureaServerClient().diveSocial(
            ["action": "friend_request",
             "handle": foundHandle, "via": foundVia])
        notice = reply["requested"] as? Bool == true
            ? "@" + foundHandle + " へ友達追加を申請しました。"
            : "申請できませんでした（相手の知らない人からの"
                + "連絡制限、またはログインが必要です）。"
    }

    /// 自分のドメインでエージェントメール（名前@自分の
    /// ドメイン）。DNS TXT所有確認が通るまで準備中。
    private var domainSection: some View {
        section("自分のドメインのメール（準備中）") {
            Text(AureaUserIdSearch.domainNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            field("自分のドメイン（例: example.com）",
                  text: $domainInput)
                .keyboardType(.URL)
            field("名前（例: vert）", text: $localInput)
            Button("ドメインを登録して所有確認へ（準備中）") {
                Task { await registerDomain() }
            }
            .frame(minHeight: 48)
            Button("所有確認を再チェック") {
                Task { await verifyDomain() }
            }
            .frame(minHeight: 48)
            if let domainMessage {
                Text(domainMessage)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ForEach(AureaUserIdSearch.dnsGuide, id: \.0) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.0)
                        .font(.system(size: 15,
                                      weight: .semibold))
                        .foregroundStyle(.white)
                    Text(item.1)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func registerDomain() async {
        if let error = AureaUserIdSearch
            .validateDomain(domainInput) {
            domainMessage = error
            return
        }
        if let error = AureaUserIdSearch
            .validateLocalPart(localInput) {
            domainMessage = error
            return
        }
        let reply = await AureaServerClient().diveSocial(
            ["action": "domain_register",
             "domain": domainInput.lowercased(),
             "local_part": localInput.lowercased()])
        if let domains = reply["domains"] as? [[String: Any]],
           let row = domains.first(where: {
               ($0["domain"] as? String)
                   == domainInput.lowercased() }) {
            domainMessage = "DNSにTXTを設定してください: "
                + ((row["txt_name"] as? String) ?? "")
                + " = " + ((row["txt_value"] as? String) ?? "")
                + "。確認が通るまで準備中です。"
        } else {
            domainMessage = "登録できませんでした（準備中、"
                + "またはログインが必要です）。"
        }
    }

    private func verifyDomain() async {
        let reply = await AureaServerClient().diveSocial(
            ["action": "domain_verify",
             "domain": domainInput.lowercased()])
        domainMessage = reply["verified"] as? Bool == true
            ? "所有確認が通りました。"
                + localInput.lowercased() + "@"
                + domainInput.lowercased()
                + " で検索できるようになります。"
            : ((reply["note"] as? String)
                ?? "まだ確認できていません（準備中）。")
    }

    private var safetySection: some View {
        section("安全・同意") {
            Toggle("自分の電話番号で検索されることを許可する（既定OFF）",
                   isOn: $phoneOptIn)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .onChange(of: phoneOptIn) { _, checked in
                    UserDefaults.standard.set(
                        checked,
                        forKey: "aurea_user_id_phone_opt_in")
                    notice = checked
                        ? "許可をONにしました。実配線後は電話番号で"
                            + "検索される対象になります。"
                            + "番号そのものは表示しません（準備中）。"
                        : "許可をOFFにしました。電話番号では検索されません（既定）。"
                }
            Toggle("知らない人からの連絡を制限する（既定でON）",
                   isOn: $strangerLimit)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .onChange(of: strangerLimit) { _, checked in
                    UserDefaults.standard.set(
                        checked,
                        forKey: "aurea_user_id_stranger_limit")
                    notice = checked
                        ? "制限をONにしました（既定）。"
                        : "制限をOFFにしました。知らない人からも"
                            + "連絡が来るようになります（準備中）。"
                }
            ForEach(AureaUserIdSearch.safety, id: \.0) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.0)
                        .font(.system(size: 16,
                                      weight: .semibold))
                        .foregroundStyle(.white)
                    Text(item.1)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func field(
        _ hint: String, text: Binding<String>
    ) -> some View {
        TextField(hint, text: text)
            .font(.system(size: 16))
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(Aurea.navy))
            .foregroundStyle(.white)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
    }

    private func section(
        _ title: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.line, lineWidth: 1))
    }

    private func chip(
        _ label: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Capsule().fill(Aurea.navy))
                .overlay(Capsule().strokeBorder(
                    Aurea.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
