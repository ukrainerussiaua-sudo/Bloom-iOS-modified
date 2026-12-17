//
//  SettingsAboutView.swift
//  Bloom
//

import SwiftUI

struct SettingsAboutView: View {
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL

    private let contactEmail = "contact@thebloom.pw"

    /// The BloomRoot release bundled with this build.
    private var bloomRootVersion: String {
        "v\(BloomRootClient.version)"
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    private var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
    }

    private var bundleID: String {
        Bundle.main.bundleIdentifier ?? "—"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.spacing.lg) {
                card
                linksCard
            }
            .padding(.horizontal, Theme.spacing.lg)
            .padding(.vertical, Theme.spacing.xxl)
        }
        .scrollIndicators(.hidden)
        .background(Theme.colors.background)
        .bloomScrollEdgeHidden()
        .contentMargins(.bottom, SettingsLayout.bottomContentMargin, for: .scrollContent)
        .toolbarTitle("About")
        .topVariableBlur()
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: Theme.spacing.lg) {
            header
            details
        }
        .padding(Theme.spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Theme.colors.foreground,
            in: RoundedRectangle(cornerRadius: Theme.radius.xl, style: .continuous)
        )
    }

    private var header: some View {
        HStack(spacing: Theme.spacing.lg) {
            Image("GiantLogo")
                .resizable()
                .scaledToFit()
                .frame(width: SettingsLayout.aboutLogoSize, height: SettingsLayout.aboutLogoSize)
                .clipShape(RoundedRectangle(cornerRadius: SettingsLayout.aboutLogoRadius, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Theme.spacing.micro) {
                Text("Bloom for iOS")
                    .font(.system(size: SettingsLayout.aboutTitleFontSize, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.colors.text)

                Text("Version \(version) (\(build))")
                    .font(.system(size: SettingsLayout.valueFontSize, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.colors.secondaryText)
            }
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Theme.spacing.micro) {
            Text("Bloom root: \(bloomRootVersion)")
                .font(.system(size: SettingsLayout.valueFontSize, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.colors.secondaryText)

            Text("Package name: \(bundleID)")
                .font(.system(size: SettingsLayout.valueFontSize, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.colors.secondaryText)
        }
    }

    private var linksCard: some View {
        VStack(spacing: 0) {
            Button {
                router.presentModal(.legalDocument(.privacy))
            } label: {
                SettingsRowView(title: "Privacy Policy") {
                    SettingsChevron()
                }
                .aboutRowStyle()
            }
            .buttonStyle(.plain)

            divider

            Button {
                router.presentModal(.legalDocument(.terms))
            } label: {
                SettingsRowView(title: "Terms of Use") {
                    SettingsChevron()
                }
                .aboutRowStyle()
            }
            .buttonStyle(.plain)

            divider

            Button(action: openContact) {
                SettingsRowView(title: "Contact") {
                    HStack(spacing: Theme.spacing.micro) {
                        Text(verbatim: contactEmail)
                            .font(.system(size: SettingsLayout.valueFontSize, weight: .regular, design: .rounded))
                            .foregroundStyle(Theme.colors.secondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        SettingsChevron()
                    }
                }
                .aboutRowStyle()
            }
            .buttonStyle(.plain)
        }
        .background(
            Theme.colors.foreground,
            in: RoundedRectangle(cornerRadius: Theme.radius.xl, style: .continuous)
        )
    }

    private var divider: some View {
        Rectangle()
            .fill(Theme.colors.border)
            .frame(height: 1)
            .padding(.leading, SettingsLayout.rowHorizontalInset)
    }

    private func openContact() {
        guard let url = URL(string: "mailto:\(contactEmail)") else { return }
        openURL(url)
    }
}

private extension View {
    func aboutRowStyle() -> some View {
        padding(.vertical, SettingsLayout.rowVerticalInset)
            .padding(.horizontal, SettingsLayout.rowHorizontalInset)
    }
}

#Preview {
    NavigationStack {
        SettingsAboutView()
    }
    .environment(Router())
}
