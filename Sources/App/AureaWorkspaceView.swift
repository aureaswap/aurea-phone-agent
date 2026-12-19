// AUREA workspace (build 15, preparing): tasks / memory / files /
// schedules / artifacts / goals / feed / pins kept on this iPhone,
// plus the agent e-mail name choice (<name>@aurea.ai, preparing —
// no mail is sent or received yet) and connection states. Server
// sync and real account connections are not live yet; everything
// here is labelled preparing and nothing leaves the device.
#if !LAB_PAD
import SwiftUI

struct AureaWorkspaceView: View {
    private struct Item: Identifiable, Codable {
        var id = UUID()
        var text: String
    }

    private static let tabs: [(key: String, label: String, icon: String)] = [
        ("tasks", "タスク", "checklist"),
        ("memory", "記憶", "brain"),
        ("files", "ファイル", "folder"),
        ("schedules", "定期・監視", "clock.arrow.circlepath"),
        ("artifacts", "成果物", "doc.richtext"),
        ("goals", "目標", "target"),
        ("feed", "フィード・提案", "sparkles"),
        ("pins", "ピン留め", "pin"),
    ]

    @State private var tab = "tasks"
    @State private var draft = ""
    @State private var items: [String: [Item]] = [:]
    @AppStorage("aurea.agentEmailName") private var emailName = ""

    private var emailValid: Bool {
        let name = emailName.trimmingCharacters(in: .whitespaces).lowercased()
        guard (3...30).contains(name.count) else { return false }
        let allowed = CharacterSet(charactersIn:
            "abcdefghijklmnopqrstuvwxyz0123456789._-")
        return name.unicodeScalars.allSatisfy { allowed.contains($0) }
            && !name.hasPrefix(".") && !name.hasSuffix(".")
            && !name.contains("..")
    }

    var body: some View {
        List {
            Section {
                VertStageView(state: .idle,
                              detail: "ヴェルトと働く場所（準備中）",
                              size: 140)
                    .listRowBackground(Color.clear)
            }
            Section {
                Picker("種類", selection: $tab) {
                    ForEach(Self.tabs, id: \.key) { entry in
                        Label(entry.label, systemImage: entry.icon)
                            .tag(entry.key)
                    }
                }
                .pickerStyle(.menu)
                HStack {
                    TextField("追加する内容", text: $draft, axis: .vertical)
                        .lineLimit(1...3)
                    Button("追加") { add() }
                        .disabled(draft.trimmingCharacters(
                            in: .whitespaces).isEmpty)
                }
                let list = items[tab] ?? []
                if list.isEmpty {
                    Text("まだありません").foregroundStyle(Theme.ink2)
                } else {
                    ForEach(list) { item in
                        Text(item.text)
                    }
                    .onDelete { offsets in
                        items[tab]?.remove(atOffsets: offsets)
                        save()
                    }
                }
            } header: {
                Text("ワークスペース（準備中・このiPhone内に保存）")
            } footer: {
                Text("サーバー同期は準備中です。保存した内容はこのiPhoneの外へ送られません。")
            }

            Section {
                HStack {
                    TextField("名前（自由に選べます）", text: $emailName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("@aurea.ai").foregroundStyle(Theme.ink2)
                }
                if emailName.isEmpty {
                    Text("エージェントのメールアドレスの名前を選べます（準備中）。")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                } else if emailValid {
                    Text("\(emailName.lowercased())@aurea.ai（準備中・まだ送受信できません）")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                } else {
                    Text("3〜30文字、英小文字・数字・. _ - のみ使えます。")
                        .font(.footnote).foregroundStyle(Theme.stop)
                }
            } header: {
                Text("エージェントのメール（準備中）")
            } footer: {
                Text("送信は毎回あなたの承認が必要です。添付ファイルやメール内のリンクは開きません。")
            }

            Section {
                ForEach(["メール", "カレンダー", "ファイル", "SNS", "業務",
                         "電話代行", "本人ブラウザ", "ウォッチ",
                         "家庭内端末"], id: \.self) { name in
                    HStack {
                        Text(name)
                        Spacer()
                        Text("準備中").font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                }
            } header: {
                Text("接続（準備中）")
            }
        }
        .navigationTitle("ワークスペース")
        .onAppear { load() }
    }

    private func add() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        items[tab, default: []].insert(Item(text: text), at: 0)
        draft = ""
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: "aurea.workspace.v1")
        }
    }

    private func load() {
        guard items.isEmpty,
              let data = UserDefaults.standard.data(
                forKey: "aurea.workspace.v1"),
              let decoded = try? JSONDecoder().decode(
                [String: [Item]].self, from: data) else { return }
        items = decoded
    }
}
#endif
