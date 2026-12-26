// In-chat image/video creation card (2026-12-26).
// Lives inside the chat screen above the composer,
// like the AI電話 confirm card: the user confirms
// content / ratio / seconds / quality / price here,
// creation runs on the existing /api/ai/chat media
// features, and the finished image/video is shown,
// saved, shared, redone or edited without leaving
// the chat. Image creation stays 準備中 (disabled)
// until the GET probe reports image_configured;
// video keeps its 準備中 pill while the probe reports
// preparing/unverified and starts only from this
// card's confirm button. On-device free video is not
// implemented and is shown as 準備中. Pure rules:
// AureaMediaCreate (Core).
#if !LAB_PAD
import SwiftUI
import UIKit
import AVKit
import Photos

@MainActor
final class AureaMediaCardStore: ObservableObject {
    @Published var card: AureaMediaCreate.Card?
    @Published var probe = AureaMediaCreate.Probe()
    @Published var notice = ""
    /// Last media request in this chat, for edit
    /// instructions (「これを夜にして」).
    private(set) var lastRequest:
        AureaMediaCreate.Request?
    private var job: Task<Void, Never>?

    var signedIn: Bool { AureaKeychain.signedIn }

    func offer(_ request: AureaMediaCreate.Request) {
        job?.cancel()
        card = AureaMediaCreate.Card(request: request)
        lastRequest = request
        notice = ""
        Task { await refreshProbe() }
    }

    func refreshProbe() async {
        let body = await AureaServerClient().mediaProbe()
        if (body["ok"] as? Bool) == true {
            probe = AureaMediaCreate.Probe.parse(body)
        }
    }

    func close() {
        guard card?.phase != .running else { return }
        card = nil
        notice = ""
    }

    func start(emergencyStopped: Bool,
               onHistory: @escaping (String) -> Void) {
        guard var current = card,
              current.canStart(
                signedIn: signedIn,
                emergencyStopped: emergencyStopped,
                probe: probe),
              current.begin() else { return }
        card = current
        lastRequest = current.request
        notice = ""
        let request = current.request
        job?.cancel()
        job = Task { [weak self] in
            await self?.run(request,
                            onHistory: onHistory)
        }
    }

    private func run(
        _ request: AureaMediaCreate.Request,
        onHistory: @escaping (String) -> Void
    ) async {
        let client = AureaServerClient()
        var result = AureaMediaCreate.parseResult(
            await client.mediaCreate(request))
        // Poll while the server reports a running job
        // (video). Bounded: 5s x 60 = 5 minutes.
        var polls = 0
        while result.isRunning, polls < 60,
              !Task.isCancelled {
            card?.jobId = result.jobId
            card?.pollToken = result.pollToken
            try? await Task.sleep(
                nanoseconds: 5_000_000_000)
            if Task.isCancelled { return }
            guard let jobId = result.jobId else { break }
            result = AureaMediaCreate.parseResult(
                await client.mediaPoll(
                    jobId: jobId,
                    pollToken: result.pollToken ?? ""))
            polls += 1
        }
        guard !Task.isCancelled, card != nil else {
            return
        }
        if let url = result.url {
            card?.finish(url: url,
                         charged: result.charged)
            if let done = card {
                lastRequest = done.request
            }
            onHistory(
                AureaMediaCreate.label(5) + ": "
                + request.prompt + "\n" + url)
        } else {
            let message = Self.friendlyError(
                result.errorText)
            card?.fail(message)
            onHistory(
                AureaMediaCreate.label(6) + ": "
                + message)
        }
    }

    static func friendlyError(_ raw: String?) -> String {
        switch raw {
        case "not_signed_in":
            return AureaMediaCreate.label(22)
        case "preparing", "ai_image_not_configured",
             "ai_media_preparing", "not_registered":
            return AureaMediaCreate.label(2)
        case "network", nil, "":
            return AureaMediaCreate.label(6)
        default:
            return String((raw ?? "").prefix(160))
        }
    }

    /// Save finished media to Photos. Image via
    /// UIImageWriteToSavedPhotosAlbum, video via
    /// PHPhotoLibrary; both need the add-only usage
    /// description in Info.plist.
    func save() {
        guard let urlText = card?.resultURL,
              let url = URL(string: urlText),
              let kind = card?.request.kind else {
            return
        }
        notice = ""
        Task { [weak self] in
            do {
                let (data, _) = try await URLSession
                    .shared.data(from: url)
                switch kind {
                case .image:
                    guard let image = UIImage(
                        data: data) else {
                        throw URLError(.cannotDecodeContentData)
                    }
                    UIImageWriteToSavedPhotosAlbum(
                        image, nil, nil, nil)
                case .video:
                    let file = FileManager.default
                        .temporaryDirectory
                        .appendingPathComponent(
                            "aurea-media-\(UUID().uuidString).mp4")
                    try data.write(to: file)
                    try await PHPhotoLibrary.shared()
                        .performChanges {
                            PHAssetChangeRequest
                                .creationRequestForAssetFromVideo(
                                    atFileURL: file)
                        }
                }
                self?.notice =
                    AureaMediaCreate.label(24)
            } catch {
                self?.notice =
                    AureaMediaCreate.label(6)
            }
        }
    }
}

struct AureaMediaCreateCardView: View {
    @ObservedObject var store: AureaMediaCardStore
    let emergencyStopped: Bool
    var onHistory: (String) -> Void

    var body: some View {
        if let card = store.card {
            // Build 110: the card is a fixed sibling
            // above the composer, so an uncapped card
            // (video rows / finished image) pushed the
            // composer and bottom nav off-screen, the
            // same defect seen on Android. Cap the card
            // and scroll inside it instead.
            ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                header(card)
                contentField(card)
                ratioRow(card)
                if card.request.kind == .video {
                    videoRows(card)
                }
                Text(AureaMediaCreate.priceLine(
                    card.request, probe: store.probe))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                statusRows(card)
                if card.phase == .done,
                   let urlText = card.resultURL,
                   let url = URL(string: urlText) {
                    mediaView(card, url: url)
                    if let charged = card.charged {
                        Text(AureaMediaCreate
                            .formatCredits(charged)
                            + " "
                            + AureaMediaCreate.label(16))
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                if !store.notice.isEmpty {
                    Text(store.notice)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                actionRows(card)
            }
            }
            .frame(maxHeight: 380)
            .padding(14)
            .background(Theme.surface,
                        in: RoundedRectangle(
                            cornerRadius: 18,
                            style: .continuous))
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .accessibilityIdentifier("media-create-card")
        }
    }

    private func header(
        _ card: AureaMediaCreate.Card
    ) -> some View {
        HStack(spacing: 8) {
            Text(AureaMediaCreate.label(
                card.request.kind == .image ? 0 : 1))
                .font(.headline)
                .foregroundStyle(Theme.ink)
            if store.probe.isPreparing(
                card.request.kind) {
                Text(AureaMediaCreate.label(2))
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.key, in: Capsule())
                    .foregroundStyle(Theme.ink2)
                    .accessibilityIdentifier(
                        "media-preparing-pill")
            }
            Spacer()
            if card.phase != .running {
                Button(AureaMediaCreate.label(20)) {
                    store.close()
                }
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
            }
        }
    }

    private func contentField(
        _ card: AureaMediaCreate.Card
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(AureaMediaCreate.label(21))
                .font(.caption)
                .foregroundStyle(Theme.ink2)
            TextField(
                AureaMediaCreate.label(21),
                text: Binding(
                    get: {
                        store.card?.request.prompt ?? ""
                    },
                    set: { value in
                        store.card?.request.prompt =
                            String(value.prefix(500))
                    }),
                axis: .vertical)
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .disabled(card.phase == .running)
                .accessibilityIdentifier(
                    "media-prompt-field")
        }
    }

    private func chip(
        _ title: String, selected: Bool,
        disabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(title, action: action)
            .font(.subheadline.bold())
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(
                selected ? Color.black : Theme.ink)
            .background(
                selected ? AureaReadable.gold
                         : Theme.key,
                in: Capsule())
            .disabled(disabled)
            .opacity(disabled ? 0.45 : 1)
    }

    private func ratioRow(
        _ card: AureaMediaCreate.Card
    ) -> some View {
        HStack(spacing: 8) {
            ForEach(AureaMediaCreate.Ratio.allCases,
                    id: \.self) { ratio in
                chip(
                    AureaMediaCreate.ratioLabel(ratio),
                    selected:
                        card.request.ratio == ratio,
                    disabled: card.phase == .running
                ) {
                    store.card?.request.ratio = ratio
                }
            }
        }
    }

    private func videoRows(
        _ card: AureaMediaCreate.Card
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // AI動画 vs 端末作成（無料・準備中）: the
            // distinction is shown honestly; the free
            // on-device route cannot be picked yet.
            HStack(spacing: 8) {
                chip(AureaMediaCreate.label(23),
                     selected: true,
                     disabled: card.phase == .running) {}
                chip(AureaMediaCreate.label(19) + "・"
                     + AureaMediaCreate.label(2),
                     selected: false, disabled: true) {}
            }
            HStack(spacing: 8) {
                ForEach([5, 10], id: \.self) { seconds in
                    chip("\(seconds)"
                         + AureaMediaCreate.label(14),
                         selected:
                            card.request.seconds
                                == seconds,
                         disabled:
                            card.phase == .running) {
                        store.card?.request.seconds =
                            seconds
                    }
                }
            }
            HStack(spacing: 8) {
                Text(AureaMediaCreate.label(15))
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                ForEach(["480p", "720p", "1080p"],
                        id: \.self) { resolution in
                    chip(resolution,
                         selected:
                            card.request.resolution
                                == resolution,
                         disabled:
                            card.phase == .running) {
                        store.card?.request.resolution =
                            resolution
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func statusRows(
        _ card: AureaMediaCreate.Card
    ) -> some View {
        if card.phase == .running {
            HStack(spacing: 8) {
                ProgressView()
                Text(AureaMediaCreate.label(4))
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
            }
        }
        if card.phase == .failed {
            Text(card.errorText)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        if !store.signedIn {
            Text(AureaMediaCreate.label(22))
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        if emergencyStopped {
            Text(AureaMediaCreate.label(25))
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
    }

    @ViewBuilder
    private func mediaView(
        _ card: AureaMediaCreate.Card, url: URL
    ) -> some View {
        switch card.request.kind {
        case .image:
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image.resizable()
                        .scaledToFit()
                        .frame(maxHeight: 240)
                        .clipShape(RoundedRectangle(
                            cornerRadius: 12))
                } else if phase.error != nil {
                    Text(AureaMediaCreate.label(6))
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity,
                               minHeight: 160)
                }
            }
            .accessibilityIdentifier("media-result-image")
        case .video:
            VideoPlayer(player: AVPlayer(url: url))
                .frame(height: 220)
                .clipShape(RoundedRectangle(
                    cornerRadius: 12))
                .accessibilityIdentifier(
                    "media-result-video")
        }
    }

    @ViewBuilder
    private func actionRows(
        _ card: AureaMediaCreate.Card
    ) -> some View {
        if card.phase == .done,
           let urlText = card.resultURL,
           let url = URL(string: urlText) {
            HStack(spacing: 8) {
                chip(AureaMediaCreate.label(7),
                     selected: false, disabled: false) {
                    store.save()
                }
                ShareLink(item: url) {
                    Text(AureaMediaCreate.label(8))
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity,
                               minHeight: 44)
                        .foregroundStyle(Theme.ink)
                        .background(Theme.key,
                                    in: Capsule())
                }
            }
            HStack(spacing: 8) {
                chip(AureaMediaCreate.label(9),
                     selected: false, disabled: false) {
                    store.card?.backToEditing()
                    store.start(
                        emergencyStopped:
                            emergencyStopped,
                        onHistory: onHistory)
                }
                chip(AureaMediaCreate.label(10),
                     selected: false, disabled: false) {
                    store.card?.backToEditing()
                }
            }
        } else {
            let enabled = card.canStart(
                signedIn: store.signedIn,
                emergencyStopped: emergencyStopped,
                probe: store.probe)
            Button(
                card.phase == .running
                    ? AureaMediaCreate.label(4)
                    : AureaMediaCreate.label(3)
            ) {
                store.start(
                    emergencyStopped: emergencyStopped,
                    onHistory: onHistory)
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(Color.black)
            .background(AureaReadable.gold,
                        in: Capsule())
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.45)
            .accessibilityIdentifier("media-create-start")
        }
    }
}
#endif
