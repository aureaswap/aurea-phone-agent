// AUREA Dive build 65/104: ReplayKit Broadcast Upload Extension.
// The user starts/stops sharing from the system picker every
// time (no always-on sharing). Frames are throttled (about
// every 2 seconds) and downscaled on-device to at most
// 720px before the newest JPEG and a state file go to the
// App Group container for the app preview / AI gate.
// This extension itself sends nothing externally; sending
// is the app's gated path (consent default OFF, approval,
// emergency stop, secret-screen block). The frame file is
// deleted when sharing pauses/finishes so a secret screen
// is never kept. ScreenCaptureKit path is untouched.
import Foundation
import CoreGraphics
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
        // Never let a previous session's frame be
        // previewed or sent as this session's screen.
        deleteFrame()
        if emergencyStopped {
            writeState("emergency-stopped")
        } else {
            writeState("started")
        }
    }

    /// Build 104: the app mirrors its emergency stop
    /// into the App Group. While stopped this extension
    /// writes no frames and deletes any existing one.
    /// The broadcast itself still ends only by the
    /// user's own system tap.
    private var emergencyStopped: Bool {
        UserDefaults(suiteName: Self.appGroup)?
            .object(forKey:
                "aurea.screenShareEmergencyStopped")
            as? Bool == true
    }

    override func broadcastPaused() {
        deleteFrame()
        writeState("paused")
    }
    override func broadcastResumed() { writeState("started") }
    override func broadcastFinished() {
        deleteFrame()
        writeState("finished")
    }

    private func deleteFrame() {
        guard let container else { return }
        try? FileManager.default.removeItem(
            at: container.appendingPathComponent(
                "latest-frame.jpg"))
    }

    /// Downscale to at most 720px on the long side,
    /// on-device, before any storage or sending.
    private func downscaled(_ image: CGImage) -> CGImage {
        let longest = max(image.width, image.height)
        guard longest > 720 else { return image }
        let scale = 720.0 / Double(longest)
        let width = max(1, Int(Double(image.width) * scale))
        let height = max(1, Int(Double(image.height) * scale))
        guard let context = CGContext(
            data: nil, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast
                .rawValue) else { return image }
        context.interpolationQuality = .medium
        context.draw(image, in: CGRect(
            x: 0, y: 0, width: width, height: height))
        return context.makeImage() ?? image
    }

    override func processSampleBuffer(
        _ sampleBuffer: CMSampleBuffer,
        with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video else { return }
        videoFrames += 1
        // About every 2 seconds at 30fps: keep only the
        // newest frame for the app preview / on-device
        // AI screen reading.
        guard videoFrames % 60 == 1 else { return }
        if emergencyStopped {
            deleteFrame()
            writeState("emergency-stopped")
            return
        }
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(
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
            destination, downscaled(cgImage),
            [kCGImageDestinationLossyCompressionQuality: 0.55]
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
