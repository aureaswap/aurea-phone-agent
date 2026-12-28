// Earn-routes list sheet (build 110, 2026-12-26;
// directory wiring 2026-12-27): shows every route
// with its real status pill and approval basis.
// This sheet never executes a route itself: a row
// with its own menu sheet hands over through
// `openRoute` (menu item id) when the parent wires
// it, approval routes still confirm in their own
// sheet, and preparing routes stay 準備中.
#if !LAB_PAD
import SwiftUI

struct AureaEarnRoutesView: View {
    var close: () -> Void
    /// Optional hand-over to the route's own menu
    /// sheet. nil (current call site) = rows are
    /// display-only, exactly as before.
    var openRoute: ((String) -> Void)? = nil

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(AureaEarnRoutes.title)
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
                Text(AureaEarnRoutes.summaryLine)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text(AureaEarnRoutes.note)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                ForEach(AureaEarnRoutes.routes,
                        id: \.id) { route in
                    routeRow(route)
                }
            }
            .padding(16)
        }
        .background(Theme.paper.ignoresSafeArea())
        .accessibilityIdentifier("earn-routes-sheet")
    }

    @ViewBuilder
    private func routeRow(
        _ route: AureaEarnRoutes.Route
    ) -> some View {
        let menuItemId = AureaEarnRoutes
            .menuItemId(for: route)
        let content = HStack(alignment: .center,
                             spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(route.label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text(automationText(route) + "・"
                     + AureaEarnRoutes
                        .approvalText(route))
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }
            Spacer(minLength: 0)
            AureaReadablePill(
                text: route.status.rawValue,
                live: route.status == .available)
            if openRoute != nil, menuItemId != nil {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
            }
        }
        .padding(12)
        .background(
            Theme.surface,
            in: RoundedRectangle(
                cornerRadius: 16, style: .continuous))
        .accessibilityIdentifier(
            "earn-route-\(route.id)")

        if let openRoute, let menuItemId {
            Button { openRoute(menuItemId) } label: {
                content
            }
            .buttonStyle(.plain)
        } else {
            content
        }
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
