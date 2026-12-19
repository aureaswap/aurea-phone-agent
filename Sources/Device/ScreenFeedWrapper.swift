#if !targetEnvironment(simulator)
import Combine
import CoreGraphics
import Foundation

/// Screen sharing uses ScreenCaptureKit, which is iOS 27+. On older iOS the app still
/// installs and runs (board connection, setup), but sharing reports that iOS 27 is needed.
@MainActor
final class ScreenFeed: ObservableObject, PilotEyes {
    struct TextItem: Sendable {
        let text: String
        let rect: CGRect
    }
    struct Snapshot: Sendable {
        let jpeg: Data
        let pixelSize: CGSize
        let texts: [TextItem]
        let grid: ProbeLogic.Grid?
        let frameAt: Double
        let jpegSeconds, ocrSeconds: Double?
        let ocrCached: Bool
    }

    private let realBox: AnyObject?
    private var cancellable: AnyCancellable?
    @Published private(set) var stubMessage = String(localized: "Screen sharing needs iOS 27 or later. Update iOS to use screen sharing.")
    let store = ScreenStore()
    var onUnsettled: ((String) -> Void)? {
        didSet { if #available(iOS 27, *) { real?.onUnsettled = onUnsettled } }
    }

    init() {
        if #available(iOS 27, *) {
            let real = ScreenFeed27()
            realBox = real
            cancellable = real.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }
        } else {
            realBox = nil
        }
    }

    @available(iOS 27, *)
    private var real: ScreenFeed27? { realBox as? ScreenFeed27 }

    var isSharing: Bool { if #available(iOS 27, *) { return real?.isSharing ?? false }; return false }
    var choosing: Bool { if #available(iOS 27, *) { return real?.choosing ?? false }; return false }
    var message: String { if #available(iOS 27, *) { return real?.message ?? stubMessage }; return stubMessage }
    var selectionPending: Bool { if #available(iOS 27, *) { return real?.selectionPending ?? false }; return false }
    var awaitingSelection: Bool { if #available(iOS 27, *) { return real?.awaitingSelection ?? false }; return false }
    var mayAsk: Bool { if #available(iOS 27, *) { return real?.mayAsk ?? false }; return false }
    var alive: Bool { isSharing }
    var newestMotion: Double { if #available(iOS 27, *) { return real?.newestMotion ?? 0 }; return 0 }
    var caretBlinks: Bool { if #available(iOS 27, *) { return real?.caretBlinks ?? false }; return false }
    var colour: ScreenStore.Colour? { store.colour }

    func start() {
        if #available(iOS 27, *) { real?.start() } else {
            stubMessage = String(localized: "Screen sharing needs iOS 27 or later. Update iOS to use screen sharing.")
        }
    }
    func stop() async { if #available(iOS 27, *) { await real?.stop() } }
    func stop(_ text: String) async { if #available(iOS 27, *) { await real?.stop(text) } }
    func measureColour(in region: CGRect?) { if #available(iOS 27, *) { real?.measureColour(in: region) } }
    func want(_ labels: Set<String>) { if #available(iOS 27, *) { real?.want(labels) } }
    func latest() -> ScreenReading? { if #available(iOS 27, *) { return real?.latest() }; return nil }
    func reading(newerThan stamp: Double, timeout: Double) async -> ScreenReading? {
        if #available(iOS 27, *) { return await real?.reading(newerThan: stamp, timeout: timeout) }; return nil
    }
    func settled(quiet: Double, timeout: Double) async -> ScreenReading? {
        if #available(iOS 27, *) { return await real?.settled(quiet: quiet, timeout: timeout) }; return nil
    }
    func colour(in rect: CGRect, newerThan stamp: Double, timeout: Double) async -> ScreenColour? {
        if #available(iOS 27, *) { return await real?.colour(in: rect, newerThan: stamp, timeout: timeout) }; return nil
    }
    func waitForQuiet(after start: Double, verified: Bool = false, probe: Bool = false, anyFrame: Bool = false) async {
        if #available(iOS 27, *) { await real?.waitForQuiet(after: start, verified: verified, probe: probe, anyFrame: anyFrame) }
    }
    func watchMotion(_ on: Bool) { if #available(iOS 27, *) { real?.watchMotion(on) } }
    func heldGrid() async -> ProbeLogic.Grid? {
        if #available(iOS 27, *) { return await real?.heldGrid() }; return nil
    }
    func captureGrid(afterMove moved: Double, timeout: Double = 0.7) async -> (grid: ProbeLogic.Grid, frameAt: Double)? {
        if #available(iOS 27, *) { return await real?.captureGrid(afterMove: moved, timeout: timeout) }; return nil
    }
    func captureSnapshot(maxDimension: CGFloat = 768, quality: CGFloat = 0.65,
                         includeImage: Bool = true, recognize: Bool = true,
                         onJPEG: (@Sendable (Data) -> Void)? = nil, timeout: Double = 3.0) async -> Snapshot? {
        if #available(iOS 27, *) {
            return await real?.captureSnapshot(maxDimension: maxDimension, quality: quality,
                                               includeImage: includeImage, recognize: recognize,
                                               onJPEG: onJPEG, timeout: timeout)
        }
        return nil
    }
}
#endif
