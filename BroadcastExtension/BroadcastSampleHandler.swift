// AUREA Dive build 61: ReplayKit Broadcast Upload Extension.
// The user starts/stops sharing from the system picker every
// time (no always-on sharing). Frames stay on this iPhone:
// the newest frame (downscaled JPEG) and a state file go to
// the App Group container so the app can show 共有中 and a
// preview. Nothing is sent externally by this extension;
// the existing ScreenCaptureKit path is untouched.
import ReplayKit
import CoreImage
import UIKit

final class BroadcastSampleHandler: RPBroadcastSampleHandler {
    static let appGroup = "group.gg.neighbor.advpilot"
    private var videoFrames = 0
    private lazy var ciContext = CIContext()

    private var container: URL? {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Self.appGroup)
    }

    override func broadcastStarted(
        withSetupInfo setupInfo: [String: Any]?) {
        writeState("started")
    }

    override func broadcastPaused() { writeState("paused") }
    override func broadcastResumed() { writeState("started") }
    override func broadcastFinished() { writeState("finished") }

    override func processSampleBuffer(
        _ sampleBuffer: CMSampleBuffer,
        with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video else { return }
        videoFrames += 1
        // About every 2 seconds at 30fps: keep only the
        // newest frame, downscaled, for the app preview /
        // on-device AI screen reading.
        guard videoFrames % 60 == 1,
              let pixelBuffer = CMSampleBufferGetImageBuffer(
                sampleBuffer),
              let container else { return }
        let image = CIImage(cvPixelBuffer: pixelBuffer)
        let scaled = image.transformed(by: CGAffineTransform(
            scaleX: 0.5, y: 0.5))
        guard let cg = ciContext.createCGImage(
            scaled, from: scaled.extent),
              let jpeg = UIImage(cgImage: cg)
                .jpegData(compressionQuality: 0.5)
        else { return }
        try? jpeg.write(
            to: container.appendingPathComponent(
                "latest-frame.jpg"),
            options: .atomic)
    }

    private func writeState(_ state: String) {
        guard let container else { return }
        let text = "\(state) \(Int(Date().timeIntervalSince1970))"
        try? text.write(
            to: container.appendingPathComponent("state.txt"),
            atomically: true, encoding: .utf8)
    }
}
