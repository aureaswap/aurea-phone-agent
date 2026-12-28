import Foundation

/// Operation latency budget (preparing, 2026-12-28):
/// one voice instruction, from the shared frame the
/// model saw to the tap landing and the screen
/// settling. The target is a 10-second-class total;
/// each stage is measured on device and logged as
/// numbers only (never screen or speech content), so
/// a slow run says which stage ate the budget.
/// Approval waits are the user's time, not latency,
/// and are excluded by the caller.
struct AureaOperationLatency {
    /// Frame capture + encode + upload.
    var frame = 0.0
    /// Model decision round trip.
    var model = 0.0
    /// Board HID pointer move + click.
    var pointer = 0.0
    /// Waiting for the screen to come to rest.
    var settle = 0.0

    static let targetSeconds = 10.2

    var total: Double { frame + model + pointer + settle }

    var withinTarget: Bool { total <= Self.targetSeconds }

    /// The stage that ate the most, for the work log.
    var slowestStage: String {
        let stages = [("frame", frame), ("model", model),
                      ("pointer", pointer), ("settle", settle)]
        return stages.max { $0.1 < $1.1 }?.0 ?? "frame"
    }

    func line() -> String {
        func ms(_ key: String, _ seconds: Double) -> String {
            "\(key)=\(Int((max(0, seconds) * 1000).rounded()))"
        }
        return ["op-latency", ms("frame", frame),
                ms("model", model), ms("pointer", pointer),
                ms("settle", settle), ms("total", total),
                "target=\(withinTarget ? 1 : 0)",
                "slowest=\(slowestStage)"]
            .joined(separator: " ")
    }
}
