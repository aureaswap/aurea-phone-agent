// 無料特典 sheet (2026-12-27): dedicated screen for
// the freeBenefits menu item, which used to open a
// 準備中 alert only while AureaFreeBenefits sat in
// Core with no screen. Measured live 2026-12-27:
// https://aureaswap.com/free-benefits is 200 and
// every offer is still リンク未設定・準備中, so this
// sheet lists the real offers with their listing
// basis, shows no sign-up button and invents no
// benefit amount. A sign-up link appears only when
// Core carries a real link (signUpShown). Read-only:
// nothing is sent, so no approval gate is needed;
// opening the official page is the user's own tap.
#if !LAB_PAD
import SwiftUI

struct AureaFreeBenefitsView: View {
    var close: () -> Void = {}

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(AureaFreeBenefits.title)
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    AureaReadablePill(
                        text: AureaFreeBenefits.prLabel)
                    AureaReadablePill(
                        text: AureaFreeBenefits.preparing)
                    Spacer(minLength: 0)
                    Button("閉じる") { close() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                        .frame(minWidth: 44, minHeight: 44)
                        .accessibilityIdentifier(
                            "free-benefits-close")
                }
                Text(AureaFreeBenefits.note)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text(AureaFreeBenefits.summaryLine)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text(AureaFreeBenefits.checkedLine)
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                ForEach(AureaFreeBenefits.displayOffers,
                        id: \.id) { offer in
                    offerRow(offer)
                }
                if let url = URL(
                    string: AureaFreeBenefits.pageURL) {
                    Link(destination: url) {
                        Text("公式ページで確認する")
                            .font(.subheadline
                                .weight(.semibold))
                            .frame(maxWidth: .infinity,
                                   minHeight: 48)
                    }
                    .accessibilityIdentifier(
                        "free-benefits-official-page")
                }
            }
            .padding(16)
        }
        .background(Theme.paper.ignoresSafeArea())
        .accessibilityIdentifier("free-benefits-sheet")
    }

    private func offerRow(
        _ offer: AureaFreeBenefits.Offer
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 10) {
                Text(offer.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 0)
                AureaReadablePill(
                    text: AureaFreeBenefits
                        .statusText(offer),
                    live: AureaFreeBenefits
                        .signUpShown(offer))
            }
            Text(AureaFreeBenefits.listingText(offer))
                .font(.caption)
                .foregroundStyle(Theme.ink2)
            // Sign-up action only with a real link in
            // Core; today every link is nil, so this
            // never renders and nothing can be tapped
            // into a registration that does not exist.
            if AureaFreeBenefits.signUpShown(offer),
               let link = offer.link,
               let url = URL(string: link) {
                Link(destination: url) {
                    Text("公式ページで登録する")
                        .font(.subheadline
                            .weight(.semibold))
                        .frame(maxWidth: .infinity,
                               minHeight: 48)
                }
                .accessibilityIdentifier(
                    "free-benefit-signup-\(offer.id)")
            }
        }
        .padding(12)
        .background(
            Theme.surface,
            in: RoundedRectangle(
                cornerRadius: 16, style: .continuous))
        .accessibilityIdentifier(
            "free-benefit-\(offer.id)")
    }
}
#endif
