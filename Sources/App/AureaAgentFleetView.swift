// エージェントごとのPC・ブラウザ (preparing)
// in-app screen, opened from the top-left menu.
// Same shape as the Web workspace: per-agent
// machines, switching, adding, delegating work
// (state-changing waits for approval) and
// emergency stop. No real machine is connected:
// every machine shows 準備中・未接続, registration
// never shows online, and state is stored on this
// device only. Nothing executes.
import SwiftUI

struct AureaAgentFleetView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    /// Global emergency stop lives in AureaSafety /
    /// the engine; this screen drives it too so the
    /// fleet stop and the app stop stay one state.
    var onEmergencyStop: () -> Void = {}
    var onClearEmergencyStop: () -> Void = {}
    @State private var fleet = AureaAgentFleet.load()
    @State private var notice: String? = nil
    @State private var newLabel: [String: String] = [:]
    @State private var newKind: [String: AureaAgentFleet.Kind] = [:]
    @State private var taskTitle: [String: String] = [:]
    @State private var stateChanging: [String: Bool] = [:]
    @State private var peekTarget: PeekTarget? = nil

    /// Which machine (and optionally which task) the
    /// screen-peek sheet is looking at (準備中).
    struct PeekTarget: Identifiable {
        var machineId: String
        var taskId: String?
        var id: String {
            machineId + "/" + (taskId ?? "-")
        }
    }

    private var stopped: Bool {
        fleet.emergencyStop || emergencyStopped
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    Text(AureaAgentFleet.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text("オンラインの端末：\(fleet.onlineCount)台"
                         + "（実接続はありません）")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Aurea.gold)
                    emergencySection
                    ForEach(fleet.agents) { agent in
                        agentSection(agent)
                    }
                    Text(AureaAgentFleet.secretNote)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.gold)
                    Text(AureaAgentFleet.approvalNote)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaAgentFleet.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .onAppear {
                // The app-wide stop also stops the fleet.
                if emergencyStopped && !fleet.emergencyStop {
                    fleet.setEmergencyStop(true)
                    persist()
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
            .sheet(item: $peekTarget) { target in
                peekSheet(target).aureaSheetChrome()
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image("VertFace")
                .resizable().scaledToFill()
                .frame(width: 36, height: 36)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(
                    Aurea.gold, lineWidth: 1.5))
                .accessibilityHidden(true)
            Text(AureaAgentFleet.title)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(.white)
            Spacer()
            Text(AureaAgentFleet.preparing)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(Capsule().fill(Aurea.gold))
        }
    }

    private var emergencySection: some View {
        section("緊急停止") {
            Text(stopped
                 ? "緊急停止中です。新規の作業は受け付けず、"
                    + "実行中の作業は止まっています。"
                 : "緊急停止中は新規の作業を受け付けず、"
                    + "実行中の作業も止まります。")
                .font(.system(size: 14))
                .foregroundStyle(stopped
                                 ? Aurea.warn : Aurea.muted)
            Button(stopped
                   ? "緊急停止を解除する" : "緊急停止") {
                if stopped {
                    fleet.setEmergencyStop(false)
                    onClearEmergencyStop()
                    notice = "緊急停止を解除しました。"
                        + "実端末は未接続のままです（準備中）。"
                } else {
                    fleet.setEmergencyStop(true)
                    onEmergencyStop()
                    notice = "緊急停止しました。"
                        + "新規の作業は受け付けません。"
                }
                persist()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .accessibilityIdentifier("agent-fleet-emergency")
        }
    }

    private func agentSection(
        _ agent: AureaAgentFleet.Agent
    ) -> some View {
        section(agent.name) {
            ForEach(fleet.machines(of: agent)) { machine in
                machineRow(agent: agent, machine: machine)
            }
            addMachineRow(agent)
            delegateRow(agent)
        }
    }

    private func machineRow(
        agent: AureaAgentFleet.Agent,
        machine: AureaAgentFleet.Machine
    ) -> some View {
        let active = agent.activeMachineId == machine.id
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: machine.kind.icon)
                    .foregroundStyle(Aurea.gold)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(machine.label)
                        .font(.system(
                            size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(machine.kind.label + "・"
                         + machine.status.label)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                }
                Spacer()
                if active {
                    Text("使用中")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Aurea.gold))
                } else {
                    Button("切り替える") {
                        let outcome = fleet.switchActive(
                            agentId: agent.id,
                            machineId: machine.id)
                        persist()
                        notice = outcome.ok
                            ? agent.name + "の使用中端末を"
                                + machine.label
                                + "に切り替えました"
                                + "（準備中・未接続）。"
                            : outcome.notice
                    }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "agent-fleet-switch-" + machine.id)
                }
            }
            Button("「" + machine.label + "」の"
                   + AureaAgentFleet.peekLabel
                   + "（準備中・未接続）") {
                peekTarget = PeekTarget(
                    machineId: machine.id, taskId: nil)
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier(
                "agent-fleet-peek-" + machine.id)
            ForEach(fleet.tasks(of: machine)) { task in
                HStack(spacing: 8) {
                    Text(task.title)
                        .font(.system(size: 13))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(task.status.label)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Aurea.gold)
                    Button(AureaAgentFleet.peekLabel) {
                        peekTarget = PeekTarget(
                            machineId: machine.id,
                            taskId: task.id)
                    }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "agent-fleet-peek-task-" + task.id)
                    if task.status == .awaitingApproval {
                        Button("許可する") {
                            let outcome = fleet.approveTask(
                                taskId: task.id)
                            persist()
                            notice = outcome.ok
                                ? "許可を受け付けました。"
                                    + "実端末未接続のため"
                                    + "実行はしません（準備中）。"
                                : outcome.notice
                        }
                        .frame(minHeight: 44)
                        .accessibilityIdentifier(
                            "agent-fleet-approve-" + task.id)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    /// Screen-peek sheet (準備中): never a fake frame.
    /// Shows the honest state, the last connection
    /// step for that device kind, secret-screen
    /// masking / approval gate / emergency-stop lines,
    /// and an emergency stop that blocks peeking.
    private func peekSheet(
        _ target: PeekTarget
    ) -> some View {
        let peek = fleet.peekScreen(
            machineId: target.machineId,
            taskId: target.taskId,
            appEmergencyStopped: emergencyStopped)
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Text(AureaAgentFleet.peekLabel)
                            .font(.system(
                                size: 20, weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                        Text("準備中・未接続")
                            .font(.system(
                                size: 12, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Capsule()
                                .fill(Aurea.gold))
                    }
                    if !peek.ok {
                        Text("その端末・作業が見つかりません"
                             + "でした（準備中）。")
                            .font(.system(size: 14))
                            .foregroundStyle(Aurea.muted)
                    } else {
                        Text(peek.agentName + " / "
                             + peek.machineLabel + "（"
                             + (peek.kind?.label ?? "")
                             + "）"
                             + (peek.taskTitle.map {
                                 " ・ 作業：" + $0
                             } ?? ""))
                            .font(.system(
                                size: 15, weight: .bold))
                            .foregroundStyle(.white)
                        // Frame area: deliberately empty.
                        // No sample screen, ever.
                        VStack(spacing: 8) {
                            Image(systemName: "eye.slash")
                                .font(.system(size: 28))
                                .foregroundStyle(Aurea.muted)
                                .accessibilityHidden(true)
                            Text(peek.state
                                 == "blocked_emergency_stop"
                                 ? "緊急停止中のため"
                                    + "遮断されています。"
                                 : AureaAgentFleet
                                    .peekNoFrame)
                                .font(.system(size: 13))
                                .foregroundStyle(Aurea.muted)
                                .multilineTextAlignment(
                                    .center)
                        }
                        .frame(maxWidth: .infinity,
                               minHeight: 160)
                        .background(RoundedRectangle(
                            cornerRadius: 16)
                            .fill(Aurea.navy))
                        .overlay(RoundedRectangle(
                            cornerRadius: 16)
                            .strokeBorder(
                                Aurea.line, lineWidth: 1))
                        Text(peek.stateLabel + "。"
                             + (peek.state
                                == "preparing_not_connected"
                                || peek.state
                                == "frame_source_preparing"
                                ? peek.guide : ""))
                            .font(.system(size: 14))
                            .foregroundStyle(Aurea.gold)
                        ForEach(
                            AureaAgentFleet.peekSafety,
                            id: \.self) { line in
                            Text(line)
                                .font(.system(size: 13))
                                .foregroundStyle(Aurea.muted)
                        }
                    }
                    Button(stopped
                           ? "緊急停止を解除する"
                           : "緊急停止する（覗く表示も遮断）") {
                        if stopped {
                            fleet.setEmergencyStop(false)
                            onClearEmergencyStop()
                            notice = "緊急停止を解除しました。"
                                + "実端末は未接続のままです"
                                + "（準備中）。"
                        } else {
                            fleet.setEmergencyStop(true)
                            onEmergencyStop()
                            notice = "緊急停止しました。"
                                + "覗く表示も遮断されています。"
                        }
                        persist()
                    }
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                    .accessibilityIdentifier(
                        "agent-fleet-peek-emergency")
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaAgentFleet.peekLabel)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(
                    placement: .topBarTrailing) {
                    Button("閉じる") {
                        peekTarget = nil
                    }
                }
            }
        }
    }

    private func addMachineRow(
        _ agent: AureaAgentFleet.Agent
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PC・ブラウザを追加")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(
                        AureaAgentFleet.Kind.allCases,
                        id: \.rawValue) { kind in
                        chip(kind.label,
                             on: kindFor(agent) == kind) {
                            newKind[agent.id] = kind
                        }
                    }
                }
            }
            TextField("端末の名前（例：仕事用Windows）",
                      text: binding($newLabel, agent.id))
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
            Button("追加する（準備中・未接続）") {
                let outcome = fleet.addMachine(
                    agentId: agent.id,
                    kind: kindFor(agent),
                    label: newLabel[agent.id] ?? "")
                if outcome.ok { newLabel[agent.id] = "" }
                persist()
                notice = outcome.ok
                    ? agent.name + "に端末を追加しました。"
                        + "状態は準備中・未接続です。"
                        + "登録だけではオンラインになりません。"
                    : outcome.notice
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .accessibilityIdentifier(
                "agent-fleet-add-" + agent.id)
        }
    }

    private func delegateRow(
        _ agent: AureaAgentFleet.Agent
    ) -> some View {
        let activeLabel = fleet.machine(
            agent.activeMachineId)?.label ?? "未割り当て"
        return VStack(alignment: .leading, spacing: 8) {
            Text("使用中端末（" + activeLabel + "）へ作業を任せる")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
            TextField("作業の内容（準備中・実行しません）",
                      text: binding($taskTitle, agent.id))
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
            Toggle("送信・購入・削除などの状態変更を含む",
                   isOn: binding($stateChanging, agent.id))
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .frame(minHeight: 44)
            Button("作業を任せる") {
                if stopped && !fleet.emergencyStop {
                    fleet.setEmergencyStop(true)
                }
                let changing = stateChanging[agent.id] == true
                let outcome = fleet.enqueueTask(
                    agentId: agent.id,
                    title: taskTitle[agent.id] ?? "",
                    stateChanging: changing)
                if outcome.ok { taskTitle[agent.id] = "" }
                persist()
                notice = outcome.ok
                    ? (changing
                        ? "承認待ちにしました。"
                            + "許可されるまで実行しません。"
                        : "待機中に入れました。"
                            + "実端末未接続のため"
                            + "実行はしません（準備中）。")
                    : outcome.notice
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .accessibilityIdentifier(
                "agent-fleet-delegate-" + agent.id)
        }
    }

    private func kindFor(
        _ agent: AureaAgentFleet.Agent
    ) -> AureaAgentFleet.Kind {
        newKind[agent.id] ?? .windowsPc
    }

    private func binding(
        _ store: Binding<[String: String]>, _ id: String
    ) -> Binding<String> {
        Binding(
            get: { store.wrappedValue[id] ?? "" },
            set: { store.wrappedValue[id] = $0 })
    }

    private func binding(
        _ store: Binding<[String: Bool]>, _ id: String
    ) -> Binding<Bool> {
        Binding(
            get: { store.wrappedValue[id] ?? false },
            set: { store.wrappedValue[id] = $0 })
    }

    private func persist() {
        AureaAgentFleet.save(fleet)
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
