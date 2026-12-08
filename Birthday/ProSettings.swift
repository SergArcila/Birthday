//
//  ProSettings.swift
//  Birthday
//
//  The "Birthday Pro" section at the top of Settings: an invitation when locked,
//  and the Pro options (theme, app icon, message templates) when unlocked.
//

import SwiftUI
import WidgetKit

struct ProSettingsSection: View {
    @Environment(Purchases.self) private var purchases
    @AppStorage(AppTheme.key, store: AppGroup.defaults) private var themeName = AppTheme.sunset.rawValue

    var body: some View {
        if purchases.isPro {
            Section {
                ThemePicker(selection: $themeName)
                AppIconPicker()
                NavigationLink {
                    MessageTemplatesView()
                } label: {
                    Label("Message templates", systemImage: "text.bubble")
                }
            } header: {
                HStack(spacing: 6) {
                    Text("Birthday Pro")
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
                }
            } footer: {
                Text("The theme colors the app and your widgets.")
            }
            .onChange(of: themeName) { WidgetCenter.shared.reloadAllTimelines() }
        } else {
            Section {
                ProTeaserRow(title: "Birthday Pro",
                             detail: "Themes, app icons, gift tracker, anniversaries and more.",
                             icon: "sparkles")
            }
        }
    }
}

struct ThemePicker: View {
    @Binding var selection: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Theme", systemImage: "paintpalette")
            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(AppTheme.allCases) { theme in
                        let selected = theme.rawValue == selection
                        Button { selection = theme.rawValue } label: {
                            VStack(spacing: 6) {
                                theme.mesh
                                    .frame(width: 50, height: 50)
                                    .clipShape(.circle)
                                    .overlay {
                                        Circle().strokeBorder(.white, lineWidth: selected ? 3 : 0)
                                    }
                                    .overlay {
                                        Circle().strokeBorder(theme.accent, lineWidth: selected ? 1.5 : 0)
                                            .padding(-2)
                                    }
                                Text(theme.name)
                                    .font(.caption2.weight(selected ? .semibold : .regular))
                                    .foregroundStyle(selected ? .primary : .secondary)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(theme.name))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 4)
            }
            .scrollIndicators(.hidden)
        }
    }
}

// MARK: - App icon

enum AppIconChoice: String, CaseIterable, Identifiable {
    case standard, balloon, candle, ocean, midnight

    var id: String { rawValue }

    /// Name of the alternate icon set (nil = the main AppIcon).
    var iconName: String? {
        switch self {
        case .standard: nil
        case .balloon: "AppIcon-Balloon"
        case .candle: "AppIcon-Candle"
        case .ocean: "AppIcon-Ocean"
        case .midnight: "AppIcon-Midnight"
        }
    }

    var previewImage: String {
        switch self {
        case .standard: "IconPreview-Default"
        case .balloon: "IconPreview-Balloon"
        case .candle: "IconPreview-Candle"
        case .ocean: "IconPreview-Ocean"
        case .midnight: "IconPreview-Midnight"
        }
    }

    var name: LocalizedStringResource {
        switch self {
        case .standard: "Gift"
        case .balloon: "Balloon"
        case .candle: "Candle"
        case .ocean: "Ocean"
        case .midnight: "Midnight"
        }
    }

    @MainActor static var current: AppIconChoice {
        allCases.first { $0.iconName == UIApplication.shared.alternateIconName } ?? .standard
    }

    /// Back to the standard icon (used if Pro is refunded).
    @MainActor static func resetIfNeeded() {
        guard UIApplication.shared.alternateIconName != nil else { return }
        UIApplication.shared.setAlternateIconName(nil)
    }
}

struct AppIconPicker: View {
    @State private var selection = AppIconChoice.current

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("App icon", systemImage: "app.gift")
            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(AppIconChoice.allCases) { choice in
                        let selected = choice == selection
                        Button { apply(choice) } label: {
                            VStack(spacing: 6) {
                                Image(choice.previewImage)
                                    .resizable()
                                    .frame(width: 56, height: 56)
                                    .clipShape(.rect(cornerRadius: 13))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 15)
                                            .strokeBorder(.tint, lineWidth: selected ? 2.5 : 0)
                                            .padding(-4)
                                    }
                                Text(choice.name)
                                    .font(.caption2.weight(selected ? .semibold : .regular))
                                    .foregroundStyle(selected ? .primary : .secondary)
                            }
                            .padding(4)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(choice.name))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 4)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func apply(_ choice: AppIconChoice) {
        guard choice != selection else { return }
        let previous = selection
        selection = choice
        UIApplication.shared.setAlternateIconName(choice.iconName) { error in
            if error != nil { Task { @MainActor in selection = previous } }
        }
    }
}
