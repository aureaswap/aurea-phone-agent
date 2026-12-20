// AUREA Phone Agent instruction screen (added 2026-12-19, Apache-2.0
// fork modification). Type an instruction, AUREA judges each step on
// the server, the board taps/types. Approval defaults ON per category,
// uncensored defaults OFF, emergency stop is always on screen.
// Passwords are never auto-typed. Sign-in is optional while preparing:
// without it the start fee is not charged.
#if !LAB_PAD
import SwiftUI

struct AureaAgentView: View {
    @ObservedObject var session: PilotSession
    // Shared with the chat home (MainView owns it) so approvals, the run
    // log and emergency stop are one state on both surfaces.
    @ObservedObject var engine: AureaAgentEngine
    @StateObject private var speech = AureaSpeechInput()
    @ObservedObject private var safety = AureaSafety.shared
    @State private var goal = ""
    @State private var tokenInput = ""
    @State private var signedIn = AureaKeychain.signedIn
    @State private var confirmCategory: AureaApprovalCategory?
    @State private var confirmUncensored = false
    @State private var emotion = AureaEmotionConsent.load()
    @State private var wellness = AureaWellnessConsent.load()

    var body: some View {
        List {
            // Inline approval card: the bottom sheet lives on the chat home,
            // so while this screen is up the same decision is offered here.
            // Nothing runs until 許可する is tapped (gate semantics unchanged).
            if let pending = engine.pendingApproval {
                Section {
                    Text("「\(pending.label)」を操作しようとしています（\(pending.category)）。許可するまで実行されません。")
                        .font(.subheadline.weight(.semibold))
                    HStack(spacing: 12) {
                        Button("許可しない") { engine.answerApproval(false) }
                            .buttonStyle(.bordered)
                            .frame(maxWidth: .infinity)
                            .accessibilityIdentifier("approval-deny")
                        Button("許可する") { engine.answerApproval(true) }
                            .buttonStyle(.borderedProminent)
                            .tint(Aurea.gold)
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .accessibilityIdentifier("approval-allow")
                    }
                } header: {
                    Text("承認が必要です")
                }
            }
            Section {
                VertStageView(
                    state: VertState.from(
                        listening: speech.listening,
                        running: engine.running,
                        approvalPending: engine.pendingApproval != nil,
                        emergencyStopped: safety.emergencyStopped,
                        status: engine.status),
                    detail: engine.status)
                    .listRowBackground(Color.clear)
                if !goal.trimmingCharacters(in: .whitespaces).isEmpty {
                    VertBubble(text: goal, isUser: true)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                if !engine.lastReply.isEmpty {
                    VertBubble(text: engine.lastReply)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(["Safariで天気を検索して",
                                 "Chromeで天気を検索して",
                                 "ダウンロードフォルダを開いて",
                                 "画面中央をタップして",
                                 "メモを開いてテストと入力して",
                                 "設定を開いて接続をタップして"],
                                id: \.self) { example in
                            Button(example) { goal = example }
                                .buttonStyle(.bordered)
                                .font(.footnote)
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                NavigationLink("ワークスペース・メール（準備中）") {
                    AureaWorkspaceView()
                }
            }
            Section {
                TextField("例: メモを開いてテストと入力して", text: $goal, axis: .vertical)
                    .lineLimit(2...4)
                HStack {
                    Button {
                        if speech.listening {
                            speech.stopAndDeliver()
                        } else {
                            engine.speaker.stop()
                            speech.onFinal = { text in
                                goal = text
                                engine.start(session: session, goal: text)
                            }
                            Task { await speech.start() }
                        }
                    } label: {
                        Label(speech.listening ? "聞き取り中…タップで開始" : "音声で指示",
                              systemImage: speech.listening ? "waveform" : "mic.fill")
                    }
                    .disabled(engine.running)
                    .buttonStyle(.bordered)
                    .tint(speech.listening ? Theme.stop : Theme.hero)
                    Toggle("音声で返答", isOn: $engine.voiceReplies)
                        .font(.footnote)
                }
                if speech.listening {
                    Text(speech.transcript.isEmpty ? "話してください…" : speech.transcript)
                        .font(.footnote).foregroundStyle(Theme.ink2)
                }
                if let voiceError = speech.errorMessage {
                    Text(voiceError).font(.footnote).foregroundStyle(Theme.stop)
                }
                HStack {
                    Button(engine.running ? "実行中…" : "開始") {
                        engine.start(session: session, goal: goal)
                    }
                    .disabled(engine.running || goal.trimmingCharacters(in: .whitespaces).isEmpty)
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.hero)
                    .foregroundStyle(.black)
                    if engine.running {
                        Button("停止") { engine.stopByUser() }
                            .buttonStyle(.bordered)
                    }
                    Spacer()
                    Text(engine.status).font(.footnote).foregroundStyle(Theme.ink2)
                }
                if !session.prepared {
                    Text("まだ操作できません（不足: \(session.missingReadiness.joined(separator: "・"))）。開始を押すと自動で準備します。")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                }
            } header: {
                Text("AUREAに指示する（準備中）")
            } footer: {
                Text("開始時に0.01クレジット（ログイン時のみ）。画面の文字だけをサーバーへ送り、スクリーンショットは送りません。返答の声は\(engine.speaker.voiceName)\(engine.speaker.hasHighQualityVoice ? "（高品質）" : "。設定＞アクセシビリティ＞読み上げコンテンツで高品質な日本語の声をダウンロードすると、より自然になります")。")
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
                Text("承認とモード（既定: 承認ON・無検閲OFF）")
            } footer: {
                Text("パスワードの自動入力は、どの設定でも行いません。")
            }

            Section {
                Toggle("表情・声で反応を変える（準備中）", isOn: Binding(
                    get: { emotion.enabled },
                    set: { emotion.enabled = $0; emotion.save() }))
                Toggle("　表情・視線を使う", isOn: Binding(
                    get: { emotion.face },
                    set: { emotion.face = $0; emotion.save() }))
                    .disabled(!emotion.enabled)
                Toggle("　声のトーンを使う", isOn: Binding(
                    get: { emotion.voice },
                    set: { emotion.voice = $0; emotion.save() }))
                    .disabled(!emotion.enabled)
            } header: {
                Text("表情・声の反応（既定: OFF・準備中）")
            } footer: {
                Text("端末の中だけで推定し、顔や声のデータは保存・送信しません。推定なので外れることもあります。承認や購入の判断には使いません。")
            }

            Section {
                Toggle("健康・ストレス・美容・歯チェック（準備中）", isOn: Binding(
                    get: { wellness.enabled },
                    set: { wellness.enabled = $0; wellness.save() }))
                Toggle("　健康チェック", isOn: Binding(
                    get: { wellness.health },
                    set: { wellness.health = $0; wellness.save() }))
                    .disabled(!wellness.enabled)
                Toggle("　ストレス傾向", isOn: Binding(
                    get: { wellness.stress },
                    set: { wellness.stress = $0; wellness.save() }))
                    .disabled(!wellness.enabled)
                Toggle("　美容チェック", isOn: Binding(
                    get: { wellness.beauty },
                    set: { wellness.beauty = $0; wellness.save() }))
                    .disabled(!wellness.enabled)
                Toggle("　歯の見え方チェック", isOn: Binding(
                    get: { wellness.dental },
                    set: { wellness.dental = $0; wellness.save() }))
                    .disabled(!wellness.enabled)
            } header: {
                Text("健康チェック・ストレス傾向・美容チェック・歯の見え方チェック（既定: OFF・準備中）")
            } footer: {
                Text("医療診断ではありません。表情・声から疲れ・姿勢・睡眠・呼吸・声の疲れ・食いしばり・休憩不足、ストレス、肌・唇・髪・目元や歯の見え方の傾向を端末の中だけで推定し、本人にだけ目安として示します。顔や声のデータは保存・送信しません。虫歯の有無は判定しません。体調や歯に不安があるときは医療機関・歯科医院に相談してください。")
            }

            Section {
                if signedIn {
                    Text("ログイン済み（開始時に0.01クレジット）")
                    Button("ログアウト", role: .destructive) {
                        AureaKeychain.jwt = ""
                        signedIn = false
                    }
                } else {
                    Text("未ログイン（課金なし・準備中）")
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
                    ForEach(Array(engine.log.enumerated()), id: \.offset) { _, line in
                        Text(line).font(Theme.mono)
                    }
                }
            } header: {
                Text("実行ログ")
            }
        }
        .navigationTitle("AUREAに指示する")
        .safeAreaInset(edge: .bottom) {
            if safety.emergencyStopped {
                Button("緊急停止を解除する") { safety.clearEmergencyStop() }
                    .buttonStyle(.borderedProminent).tint(Theme.signal)
                    .padding(.vertical, 8)
            } else {
                Button("緊急停止") { speech.cancel(); engine.emergencyStop() }
                    .buttonStyle(.borderedProminent).tint(Theme.stop)
                    .padding(.vertical, 8)
            }
        }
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
}
#endif
