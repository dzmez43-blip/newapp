//  JournalRow.swift
//  Lumen
//
//  List row used by Today + Journal list. Pulled out so AsyncImage shows up
//  consistently for any entry that has a coverImageURL.

import SwiftUI

struct JournalRow: View {
    @EnvironmentObject private var theme: ThemeManager
    let entry: JournalEntry

    var body: some View {
        HStack(spacing: 14) {
            cover
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.title.isEmpty ? "Untitled" : entry.title)
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)

                Text(entry.body.isEmpty ? "No content yet" : entry.body)
                    .font(LumenFont.body)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Image(systemName: entry.mood.symbol)
                        .font(.system(size: 11, weight: .semibold))
                    Text(entry.updatedAt.formatted(.relative(presentation: .named)))
                        .font(LumenFont.caption)
                }
                .foregroundStyle(theme.textTertiary)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(theme.textTertiary)
        }
        .padding(14)
        .background(theme.bgElevated)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(theme.separator, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var cover: some View {
        if let url = entry.coverImageURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty:
                    Skeleton(cornerRadius: 12)
                case .success(let image):
                    image.resizable().scaledToFill()
                case .failure:
                    placeholderIcon
                @unknown default:
                    placeholderIcon
                }
            }
        } else {
            placeholderIcon
        }
    }

    private var placeholderIcon: some View {
        ZStack {
            theme.accentSoft
            Image(systemName: entry.mood.symbol)
                .foregroundStyle(theme.accent)
        }
    }
}
