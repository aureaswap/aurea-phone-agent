#if !LAB_PAD
import UIKit
import UserNotifications

@MainActor
final class FinishNotifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = FinishNotifier()
    private let center = UNUserNotificationCenter.current()
    private var posted: (at: Double, removable: Bool)?
    private var posting: Task<Void, Never>?
    private var now: Double { ProcessInfo.processInfo.systemUptime }

    func install() { center.delegate = self }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        await MainActor.run {
            PilotSession.shared.screenInUse ? [.list] : [.banner, .list, .sound]
        }
    }

    func askIfNeeded() async {
        guard UIApplication.shared.applicationState == .active,
              await center.notificationSettings().authorizationStatus == .notDetermined,
              UIApplication.shared.applicationState == .active else { return }
        let granted = try? await center.requestAuthorization(options: [.alert, .sound])
        IntentTrace.note("notice ask result=\(granted == true ? "allowed" : "denied")")
    }

    struct Settings {
        let permission: FinishNotice.Permission
        let alert: Bool
    }

    func settings() async -> Settings {
        let settings = await center.notificationSettings()
        let alert = settings.alertSetting == .enabled
        let permission: FinishNotice.Permission
        switch settings.authorizationStatus {
        case .authorized where alert: permission = .allowed
        case .notDetermined: permission = .undecided
        default: permission = .denied
        }
        return Settings(permission: permission, alert: alert)
    }

    var bannerWait: Double {
        guard let posted, !posted.removable else { return 0 }
        return FinishNotice.clearWait(postedAgo: now - posted.at, removable: false)
    }

    func clear() async -> Double {
        // A new command can arrive while the notification daemon is accepting the previous request.
        await posting?.value
        posting = nil
        center.removePendingNotificationRequests(withIdentifiers: [FinishNotice.identifier])
        center.removeDeliveredNotifications(withIdentifiers: [FinishNotice.identifier])
        return FinishNotice.clearWait(postedAgo: posted.map { now - $0.at }, removable: posted?.removable ?? true, needsTop: false)
    }

    func markBanner(removable: Bool) { posted = (now, removable) }

    func post(ok: Bool, sound: Bool, settings: Settings, reply: String?) {
        let text = FinishNotice.text(ok: ok, reply: reply)
        let content = UNMutableNotificationContent()
        content.title = text.title
        // Build 38: notification copy never carries a secret.
        content.body = AureaSecretRedactor.redact(text.body)
        content.threadIdentifier = FinishNotice.thread
        content.interruptionLevel = .active
        content.sound = sound ? .default : nil
        let request = UNNotificationRequest(identifier: FinishNotice.identifier, content: content, trigger: nil)
        posting = Task {
            do {
                try await center.add(request)
                markBanner(removable: true)
                trace(ok: ok, via: "notification", sound: sound, settings: settings)
            } catch {
                trace(ok: ok, via: "none", sound: false, settings: settings)
            }
        }
    }

    /// Engine approval/finish local notice (2026-12-21, Android
    /// AgentNotifier parity). Distinct identifiers so the
    /// command-finish clear() never removes these. No server
    /// push (APNs) yet — local only, 準備中 for push.
    func postAgentNotice(id: String, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = AureaSecretRedactor.redact(body)
        content.threadIdentifier = FinishNotice.thread
        content.interruptionLevel = .active
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: id, content: content, trigger: nil)
        Task { try? await center.add(request) }
    }

    func postApprovalNeeded(label: String) {
        let text = AureaChatReply.approvalNotice(label: label)
        postAgentNotice(id: "aurea-agent-approval",
                        title: text.title, body: text.body)
    }

    func postEngineFinished(reason: String) {
        // Build 38: completion only; other endings are silent.
        guard let text = AureaChatReply.finishNotice(
            reason: reason) else { return }
        postAgentNotice(id: "aurea-agent-finish",
                        title: text.title, body: text.body)
    }

    func trace(ok: Bool, via: String, sound: Bool, settings: Settings) {
        IntentTrace.note("cue finish ok=\(ok ? 1 : 0) via=\(via) sound=\(sound ? 1 : 0) auth=\(settings.permission.rawValue) alert=\(settings.alert ? 1 : 0)")
    }
}
#endif
