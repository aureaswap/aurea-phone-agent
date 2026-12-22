// AUREA Dive build 61: ReplayKit Broadcast Upload Extension.
// The user starts/stops sharing from the system picker every
// time (no always-on sharing). Frames stay on this iPhone:
// the newest frame (JPEG) and a state file go to the App
// Group container so the app can show 共有中 and a preview.
// Nothing is sent externally by this extension; the
// existing ScreenCaptureKit path is untouched.
import Foundation
import CoreMedia
import ReplayKit
import VideoToolbox
import ImageIO
import UniformTypeIdentifiers

final class BroadcastSampleHandler: RPBroadcastSampleHandler {
    static let appGroup = "group.gg.neighbor.advpilot"
    private var videoFrames = 0

    private var container: URL? {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Self.appGroup)
    }

    override func broadcastStarted(
        withSetupInfo setupInfo: [String: NSObject]?) {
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
        // newest frame for the app preview / on-device
        // AI screen reading.
        guard videoFrames % 60 == 1,
              let pixelBuffer = CMSampleBufferGetImageBuffer(
                sampleBuffer),
              let container else { return }
        var cgImage: CGImage?
        let status = VTCreateCGImageFromCVPixelBuffer(
            pixelBuffer, options: nil, imageOut: &cgImage)
        guard status == noErr, let cgImage else { return }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data, UTType.jpeg.identifier as CFString, 1, nil)
        else { return }
        CGImageDestinationAddImage(
            destination, cgImage,
            [kCGImageDestinationLossyCompressionQuality: 0.5]
                as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            return
        }
        try? (data as Data).write(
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
