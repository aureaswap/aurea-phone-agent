// Earn-routes list sheet (build 110, 2026-12-26):
// the menu entry used to open a 準備中 detail text
// only, while the route data (AureaEarnRoutes) was
// already in Core with no screen. This sheet shows
// every route with its real status pill; preparing
// routes stay 準備中 and nothing executes from here.
#if !LAB_PAD
import SwiftUI

struct AureaEarnRoutesView: View {
    var close: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text("自動で貯まる・受け取る導線")
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    Button("閉じる") { close() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                        .frame(minWidth: 44, minHeight: 44)
                        .accessibilityIdentifier(
                            "earn-routes-close")
                }
                Text(AureaEarnRoutes.note)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                ForEach(AureaEarnRoutes.routes,
                        id: \.id) { route in
                    HStack(alignment: .center,
                           spacing: 10) {
                        VStack(alignment: .leading,
                               spacing: 3) {
                            Text(route.label)
                                .font(.subheadline
                                    .weight(.semibold))
                                .foregroundStyle(Theme.ink)
                            Text(automationText(route))
                                .font(.caption)
                                .foregroundStyle(
                                    Theme.ink2)
                        }
                        Spacer(minLength: 0)
                        AureaReadablePill(
                            text: route.status.rawValue,
                            live: route.status
                                == .available)
                    }
                    .padding(12)
                    .background(
                        Theme.surface,
                        in: RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous))
                    .accessibilityIdentifier(
                        "earn-route-\(route.id)")
                }
            }
            .padding(16)
        }
        .background(Theme.paper.ignoresSafeArea())
        .accessibilityIdentifier("earn-routes-sheet")
    }

    private func automationText(
        _ route: AureaEarnRoutes.Route
    ) -> String {
        switch route.automation {
        case 2: return "ほぼ自動"
        case 1: return "半自動"
        default: return "手動"
        }
    }
}
#endif
