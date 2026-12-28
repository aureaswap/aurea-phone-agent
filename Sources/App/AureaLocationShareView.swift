// AUREA Dive: 「位置情報の共有」 (2026-12-25,
// 準備中). Share my location with a friend or the
// other person's AI only while allowed: pick who
// and for how long (15分 / 1時間 / 今日いっぱい),
// see the sharing state, stop any time. Never
// always-on; the session expires by itself and
// emergency stop blocks / stops it.
//
// Honest state: delivery to the recipient and
// receiving the peer's location are NOT wired yet,
// so starting only records the allowed session on
// this phone. My own location shows on the map
// after the system permission; the peer area stays
// an honest empty state (no invented pin).
#if !LAB_PAD
import SwiftUI
import MapKit
import CoreLocation

struct AureaLocationShareView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    var openFriends: () -> Void = {}
    var openSharedSpace: () -> Void = {}

    @AppStorage(AureaLocationShare.storageKey)
    private var storedSession = ""
    @State private var audience:
        AureaLocationShare.Audience = .friend
    @State private var recipientName = ""
    @State private var duration:
        AureaLocationShare.Duration = .minutes15
    @State private var notice = ""
    @StateObject private var locator =
        AureaLocationShareLocator()

    private var session:
        AureaLocationShare.Session? {
        AureaLocationShare.liveSession(
            stored: storedSession)
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading,
                       spacing: 14) {
                    header
                    Text(AureaLocationShare.lead)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                    Text(AureaLocationShare
                            .preparingNote)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                    if emergencyStopped {
                        Label(
                            "緊急停止中は共有できません",
                            systemImage: "octagon.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(Theme.stop)
                    }
                    if let session {
                        sharingCard(session)
                    } else {
                        startCard
                    }
                    mapCard
                    peerCard
                    linkRows
                    if !notice.isEmpty {
                        Text(notice)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                    }
                    Text(AureaLocationShare.safetyNote)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                .padding(16)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle(AureaLocationShare.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(
                    placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .onAppear {
                // An expired stored session is dropped,
                // never revived (not always-on).
                if !storedSession.isEmpty,
                   session == nil {
                    storedSession = ""
                    notice = AureaLocationShare
                        .expiredText
                }
                locator.refreshIfAllowed()
            }
            .onChange(of: emergencyStopped) {
                _, stopped in
                if stopped, session != nil {
                    stopSharing(
                        AureaLocationShare.stoppedText)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "location.fill")
                .foregroundStyle(Aurea.gold)
            Text(AureaLocationShare.title)
                .font(.headline)
                .foregroundStyle(Theme.ink)
            Spacer()
            Text(AureaLocationShare.preparingPill)
                .font(.caption.bold())
                .foregroundStyle(Theme.ink2)
        }
    }

    private var startCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("誰に共有する？")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
            Picker("共有する相手",
                   selection: $audience) {
                ForEach(
                    AureaLocationShare.Audience
                        .allCases, id: \.self) {
                    Text($0.label).tag($0)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier(
                "location-share-audience")
            Text(audience.hint)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            TextField("相手の名前", text: $recipientName)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .accessibilityIdentifier(
                    "location-share-recipient")
            Text("どれくらいの時間？")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
            Picker("共有する時間",
                   selection: $duration) {
                ForEach(
                    AureaLocationShare.Duration
                        .allCases, id: \.self) {
                    Text($0.label).tag($0)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier(
                "location-share-duration")
            Button("この相手に共有を始める（準備中）") {
                startSharing()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(.black)
            .background(
                Color.yellow,
                in: RoundedRectangle(
                    cornerRadius: 12))
            .disabled(emergencyStopped)
            .accessibilityIdentifier(
                "location-share-start")
        }
        .padding(14)
        .background(
            Theme.paper,
            in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Theme.hairline))
    }

    private func sharingCard(
        _ session: AureaLocationShare.Session
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(session.statusLine(at: Date()),
                  systemImage: "location.fill")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier(
                    "location-share-status")
            Text(session.recipientLine)
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
            Text("時間：" + session.duration.label
                 + "（終わると自動で止まります）")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            Button("共有を止める") {
                stopSharing(
                    AureaLocationShare.stoppedText)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(.white)
            .background(
                Theme.stop,
                in: RoundedRectangle(
                    cornerRadius: 12))
            .accessibilityIdentifier(
                "location-share-stop")
        }
        .padding(14)
        .background(
            Theme.paper,
            in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Aurea.gold))
    }

    private var mapCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("自分の位置")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
            if let coordinate = locator.coordinate {
                Map(initialPosition: .region(
                    MKCoordinateRegion(
                        center: coordinate,
                        span: MKCoordinateSpan(
                            latitudeDelta: 0.01,
                            longitudeDelta: 0.01)))) {
                    Marker("自分", coordinate: coordinate)
                }
                .frame(height: 220)
                .clipShape(RoundedRectangle(
                    cornerRadius: 16))
                .accessibilityIdentifier(
                    "location-share-map")
                Text("この位置はこの画面の確認用です。"
                     + "相手へはまだ送られていません"
                     + "（準備中）。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            } else {
                Text(locator.notice)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Button("位置の許可をして地図で見る") {
                    locator.request()
                }
                .frame(maxWidth: .infinity,
                       minHeight: 48)
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
                .background(
                    Theme.paper,
                    in: RoundedRectangle(
                        cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Theme.hairline))
                .accessibilityIdentifier(
                    "location-share-permission")
            }
        }
    }

    private var peerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("相手の位置")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
            Text(AureaLocationShare.peerEmptyNote)
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
        }
        .padding(14)
        .frame(maxWidth: .infinity,
               alignment: .leading)
        .background(
            Theme.paper,
            in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Theme.hairline))
    }

    private var linkRows: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button("友達・メッセージを開く") {
                openFriends()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(Theme.ink)
            .background(
                Theme.paper,
                in: RoundedRectangle(
                    cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Theme.hairline))
            Button("みんなで共有を開く") {
                openSharedSpace()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .font(.subheadline.bold())
            .foregroundStyle(Theme.ink)
            .background(
                Theme.paper,
                in: RoundedRectangle(
                    cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Theme.hairline))
        }
    }

    private func startSharing() {
        let gate = AureaLocationShare.startGate(
            recipientName: recipientName,
            emergencyStopped: emergencyStopped)
        notice = AureaLocationShare.gateNotice(gate)
        guard gate == .readyPreparing else { return }
        let session = AureaLocationShare.makeSession(
            audience: audience,
            recipientName: recipientName,
            duration: duration)
        storedSession = AureaLocationShare
            .encode(session)
        locator.request()
    }

    private func stopSharing(_ text: String) {
        storedSession = ""
        notice = text
    }
}

/// One-shot own-location reader for the map above.
/// Permission is asked only from the explicit
/// button / share start; nothing is uploaded.
final class AureaLocationShareLocator:
    NSObject, ObservableObject,
    CLLocationManagerDelegate {
    @Published var coordinate:
        CLLocationCoordinate2D?
    @Published var notice =
        "許可すると、自分の位置を地図で確認できます。"

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy =
            kCLLocationAccuracyHundredMeters
    }

    func refreshIfAllowed() {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            break
        }
    }

    func request() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            notice = "位置の許可がありません。"
                + "iPhoneの設定で許可すると"
                + "地図で確認できます。"
        @unknown default:
            break
        }
    }

    func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        coordinate = locations.last?.coordinate
    }

    func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        if coordinate == nil {
            notice = "位置を取得できませんでした。"
                + "少し待ってからもう一度どうぞ。"
        }
    }

    func locationManagerDidChangeAuthorization(
        _ manager: CLLocationManager
    ) {
        refreshIfAllowed()
    }
}
#endif
