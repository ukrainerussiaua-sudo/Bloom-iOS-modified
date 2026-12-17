//
//  SettingsStorageView.swift
//  Bloom
//

import SwiftUI

struct SettingsStorageView: View {
    @State private var usage: StorageUsage?
    @State private var isClearDialogPresented = false
    @State private var isClearing = false

    var body: some View {
        List {
            Section {
                StorageCapsule(
                    documents: usage?.documents ?? 0,
                    temporary: usage?.temporary ?? 0
                )
                .listRowInsets(EdgeInsets(
                    top: 0,
                    leading: Theme.spacing.lg,
                    bottom: 0,
                    trailing: Theme.spacing.lg
                ))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }

            Section {
                storageRow(
                    title: "Documents",
                    value: usage?.formattedDocuments ?? StorageUsage.format(0),
                    detail: usage?.formattedDocumentsCount,
                    dot: Theme.colors.primary
                )
                storageRow(
                    title: "Temporary files",
                    value: usage?.formattedTemporary ?? StorageUsage.format(0),
                    detail: usage?.formattedTemporaryCount,
                    dot: Theme.colors.orange
                )
                storageRow(
                    title: "Total",
                    value: usage?.formattedTotal ?? StorageUsage.format(0),
                    detail: usage?.formattedFileCount
                )
            }

            if let usage, usage.deviceCapacity > 0 {
                Section {
                    storageRow(title: "Free space", value: StorageUsage.format(usage.deviceAvailable))
                    storageRow(title: "Device capacity", value: StorageUsage.format(usage.deviceCapacity))
                }
            }

            Section {
                Button(role: .destructive) {
                    isClearDialogPresented = true
                } label: {
                    Text("Clear temporary files")
                        .font(.system(size: SettingsLayout.rowFontSize, weight: .regular, design: .rounded))
                        .foregroundStyle(Theme.colors.red)
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled((usage?.temporary ?? 0) == 0 || isClearing)
                .settingsRowStyle()
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(SettingsLayout.sectionSpacing)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .background(Theme.colors.background)
        .bloomScrollEdgeHidden()
        .contentMargins(.bottom, SettingsLayout.bottomContentMargin, for: .scrollContent)
        .toolbarTitle("Storage")
        .topVariableBlur()
        .task { await reload() }
        .confirmationDialog(
            "Clear temporary files?",
            isPresented: $isClearDialogPresented,
            titleVisibility: .visible
        ) {
            Button("Clear", role: .destructive) {
                Task { await clear() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Temporary files can be recreated by the app.")
        }
    }

    private func storageRow(
        title: LocalizedStringKey,
        value: String,
        detail: String? = nil,
        dot: Color? = nil
    ) -> some View {
        HStack(spacing: Theme.spacing.md) {
            VStack(alignment: .leading, spacing: Theme.spacing.xxs) {
                rowTitle(title, dot: dot)

                if let detail {
                    Text(detail)
                        .font(.system(
                            size: SettingsLayout.captionFontSize,
                            weight: .regular,
                            design: .rounded
                        ))
                        .foregroundStyle(Theme.colors.secondaryText)
                }
            }

            Spacer(minLength: Theme.spacing.sm)

            Text(value)
                .font(.system(size: SettingsLayout.valueFontSize, weight: .regular, design: .rounded))
                .foregroundStyle(Theme.colors.secondaryText)
        }
        .settingsRowStyle()
    }

    private func rowTitle(_ title: LocalizedStringKey, dot: Color?) -> some View {
        HStack(spacing: Theme.spacing.sm) {
            if let dot {
                Circle()
                    .fill(dot)
                    .frame(
                        width: SettingsLayout.storageLegendDotSize,
                        height: SettingsLayout.storageLegendDotSize
                    )
            }

            Text(title)
                .font(.system(size: SettingsLayout.rowFontSize, weight: .regular, design: .rounded))
                .foregroundStyle(Theme.colors.text)
        }
    }

    private func reload() async {
        usage = await StorageUsageReader.read()
    }

    private func clear() async {
        isClearing = true
        await StorageUsageReader.clearTemporary()
        usage = await StorageUsageReader.read()
        isClearing = false
    }
}
