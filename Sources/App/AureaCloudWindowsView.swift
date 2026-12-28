// クラウドWindows (preparing) in-app screen.
// No real machine is contracted and nothing is
// connected: real machines are 0, every status
// is 準備中, the screen area and approval card
// are labelled サンプル, and power / operation /
// file actions only pass the gate and report
// 準備中. Nothing starts or executes.
import SwiftUI

struct AureaCloudWindowsView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    /// Approval decisions live in ONE place only:
    /// 入力待ち・承認. This screen only links there.
    var openInbox: () -> Void = {}
    @State private var notice: String? = nil
    @State private var selectedId: String =
        UserDefaults.standard.string(
            forKey: AureaCloudWindows.selectedMachineKey)
            ?? AureaCloudWindows.defaultMachineId
    @State private var approved = false
    @State private var composer = ""
    @State private var handoffToId: String =
        UserDefaults.standard.string(
            forKey: AureaCloudWindows.handoffDestinationKey)
            ?? "own_pc"

    private var selected: AureaCloudWindows.Machine {
        AureaCloudWindows.machine(forId: selectedId)
    }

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
                        Text(AureaCloudWindows.title)
                            .font(.system(size: 22,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(AureaCloudWindows.preparing)
                            .font(.system(size: 12,
                                          weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Capsule()
                                .fill(Aurea.gold))
                    }
                    Text(AureaCloudWindows.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaCloudWindows.sampleLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Aurea.gold)

                    machineSection
                    screenSection
                    sameEnvSection
                    operateSection
                    approvalSection
                    emergencySection
                    fileSection
                    usageSection
                    planSection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaCloudWindows.title)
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

    private var machineSection: some View {
        section("マシン一覧") {
            Text("実マシンはまだ0台・実接続はありません。"
                 + "全てのマシンの状態は準備中です。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            ForEach(AureaCloudWindows.machines) { machine in
                Button { select(machine) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(machine.name)
                                .font(.system(
                                    size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Text(machine.id == selected.id
                                 ? "選択中・"
                                    + machine.status.label
                                 : machine.status.label)
                                .font(.system(size: 11,
                                              weight: .bold))
                                .foregroundStyle(Aurea.gold)
                        }
                        Text(machine.detail)
                            .font(.system(size: 14))
                            .foregroundStyle(Aurea.muted)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity,
                           alignment: .leading)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(
                    "cloud-windows-machine-" + machine.id)
            }
            Text(AureaCloudWindows.macNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.gold)
        }
    }

    private func select(
        _ machine: AureaCloudWindows.Machine
    ) {
        selectedId = machine.id
        approved = false
        UserDefaults.standard.set(
            machine.id,
            forKey: AureaCloudWindows.selectedMachineKey)
    }

    private var screenSection: some View {
        section(selected.name) {
            HStack(spacing: 6) {
                ForEach(
                    AureaCloudWindows.MachineStatus.allCases,
                    id: \.rawValue) { status in
                    chip(status.label,
                         on: status == selected.status) {
                        notice = "実状態は準備中のみです。"
                            + "起動中・停止中は実接続後に"
                            + "実際の状態を表示します。"
                    }
                }
            }
            Text("状態：" + selected.status.label
                 + "（実接続はありません）")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            VStack(spacing: 8) {
                Image(systemName: "desktopcomputer")
                    .font(.system(size: 40))
                    .foregroundStyle(Aurea.muted)
                Text(selected.name + "の画面（サンプル）")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                Text(AureaCloudWindows.screenSampleLabel)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Aurea.gold)
            }
            .frame(maxWidth: .infinity, minHeight: 180)
            .background(RoundedRectangle(cornerRadius: 14)
                .fill(Aurea.navy))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Aurea.line, lineWidth: 1))
            HStack(spacing: 8) {
                Button("起動する（準備中）") {
                    runGate(.power)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                Button("停止する（準備中）") {
                    runGate(.power)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
        }
    }

    private var sameEnvSection: some View {
        section(AureaCloudWindows.sameEnvTitle) {
            Text(AureaCloudWindows.sameEnvNote)
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            Text(AureaCloudWindows.sameEnvSample)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Aurea.gold)
            ForEach(AureaCloudWindows.surfaces) { surface in
                Text(surface.name + "：" + surface.detail)
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.muted)
            }
            Text("同期するもの（準備中）")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
            ForEach(AureaCloudWindows.syncDomains) { domain in
                VStack(alignment: .leading, spacing: 2) {
                    Text(domain.name + "（準備中）："
                         + domain.what)
                        .font(.system(size: 14,
                                      weight: .semibold))
                        .foregroundStyle(.white)
                    Text(domain.conflictRule)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                }
            }
            Text(AureaCloudWindows.sameEnvSecretNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.gold)
            Button("今すぐ同期する（準備中）") {
                notice = AureaCloudWindows.syncNotice(
                    AureaCloudWindows.syncGate(
                        approved: approved,
                        emergencyStopped: emergencyStopped))
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            Text("セッション引き継ぎ（準備中）")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
            ForEach(AureaCloudWindows.handoffSteps,
                    id: \.self) { step in
                Text(step)
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.muted)
            }
            Text("今のマシン：" + selected.name
                 + "（選択はこの端末に保存済み）")
                .font(.system(size: 14))
                .foregroundStyle(.white)
            Text("引き継ぎ先を選ぶ")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
            ForEach(AureaCloudWindows.machines) { machine in
                chip((machine.id == handoffToId
                      ? "選択中：" : "")
                     + machine.name + "（準備中）",
                     on: machine.id == handoffToId) {
                    handoffToId = machine.id
                    UserDefaults.standard.set(
                        machine.id,
                        forKey: AureaCloudWindows
                            .handoffDestinationKey)
                }
            }
            Button("セッションを引き継ぐ（準備中）") {
                let to = AureaCloudWindows.machine(
                    forId: handoffToId)
                let gate = AureaCloudWindows.handoffGate(
                    fromMachineId: selected.id,
                    toMachineId: to.id,
                    approved: approved,
                    emergencyStopped: emergencyStopped)
                notice = AureaCloudWindows.handoffNotice(
                    gate, from: selected, to: to)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            Text(AureaCloudWindows.handoffReapproveNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.gold)
        }
    }

    private var operateSection: some View {
        section("スマホから話して操作") {
            Text("やってほしいことを入力して確認します。"
                 + "承認なしでは操作できず、"
                 + "実接続が終わるまで送信もしません。")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            TextField("操作の内容を入力（準備中・送信しません）",
                      text: $composer)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
            Button("送信前に確認する") {
                let text = composer.trimmingCharacters(
                    in: .whitespacesAndNewlines)
                let gate = AureaCloudWindows.gate(
                    action: .operate,
                    hasInput: !text.isEmpty,
                    approved: approved,
                    emergencyStopped: emergencyStopped)
                notice = (text.isEmpty
                          ? "（入力なし）" : text)
                    + "\n" + AureaCloudWindows.gateNotice(
                        gate, action: .operate)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
        }
    }

    private var approvalSection: some View {
        section("承認カード") {
            Text(AureaCloudWindows.approvalTitle)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
            Text(AureaCloudWindows.approvalSample)
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            Text("承認・却下は「入力待ち・承認」の1画面で"
                 + "行います。ここでは決めません（準備中）。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.gold)
            Button("入力待ち・承認を開く") { openInbox() }
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityIdentifier(
                    "cloud-windows-open-inbox")
        }
    }

    private var emergencySection: some View {
        section("緊急停止") {
            Text(AureaCloudWindows.emergencyLine(
                emergencyStopped: emergencyStopped))
                .font(.system(size: 14))
                .foregroundStyle(emergencyStopped
                                 ? Aurea.warn : Aurea.muted)
        }
    }

    private var fileSection: some View {
        section("ファイル受け渡し") {
            Text("スマホと選択中のマシンの間で"
                 + "ファイルを受け渡す入口です（準備中）。")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            HStack(spacing: 8) {
                Button("ファイルを送る（準備中）") {
                    runGate(.fileSend)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                Button("ファイルを受け取る（準備中）") {
                    runGate(.fileReceive)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
        }
    }

    private var usageSection: some View {
        section("使用時間とクレジット") {
            Text(AureaCloudWindows.usageLine)
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
        }
    }

    private var planSection: some View {
        section("専用PCサーバーのプラン") {
            Text("既存の3プランです。クラウドWindowsは"
                 + "Windows標準、クラウドLinuxはLinux最小／"
                 + "Linux標準に対応します（準備中・契約はしません）。")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            ForEach(AureaCloudWindows.plans) { plan in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(plan.name)
                            .font(.system(
                                size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(AureaCloudWindows.machine(
                                forId: plan.machineId).name
                             + "・" + AureaCloudWindows.preparing)
                            .font(.system(size: 11,
                                          weight: .bold))
                            .foregroundStyle(Aurea.gold)
                    }
                    Text(plan.priceLine)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                }
                .frame(maxWidth: .infinity,
                       alignment: .leading)
                .padding(.vertical, 6)
            }
            Text(AureaCloudWindows.macNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.gold)
        }
    }

    private func runGate(
        _ action: AureaCloudWindows.Action
    ) {
        let gate = AureaCloudWindows.gate(
            action: action, approved: approved,
            emergencyStopped: emergencyStopped)
        notice = AureaCloudWindows.gateNotice(
            gate, action: action)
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
        _ label: String, on: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(on ? Color.black : .white)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Capsule()
                    .fill(on ? Aurea.gold : Aurea.navy))
                .overlay(Capsule().strokeBorder(
                    Aurea.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
