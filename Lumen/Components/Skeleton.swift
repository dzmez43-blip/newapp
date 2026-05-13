//  Skeleton.swift
//  Lumen
//
//  Shimmering skeleton placeholder for list/loading states.

import SwiftUI

struct Skeleton: View {
    @EnvironmentObject private var theme: ThemeManager
    var cornerRadius: CGFloat = 10

    @State private var phase: CGFloat = -1.0

    var body: some View {
        GeometryReader { geo in
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(theme.bgInset)
                .overlay(
                    LinearGradient(
                        colors: [
                            theme.bgInset.opacity(0.0),
                            theme.bgElevated.opacity(0.6),
                            theme.bgInset.opacity(0.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 0.6)
                    .offset(x: geo.size.width * phase)
                )
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .onAppear {
                    withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                        phase = 1.6
                    }
                }
        }
    }
}

/// A skeleton row that mimics a typical list item: title + subtitle.
struct SkeletonRow: View {
    var body: some View {
        HStack(spacing: 12) {
            Skeleton(cornerRadius: 12)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 8) {
                Skeleton().frame(height: 12).frame(maxWidth: .infinity, alignment: .leading)
                Skeleton().frame(height: 10).frame(maxWidth: 180, alignment: .leading)
            }
        }
        .padding(.vertical, 6)
    }
}

/// Convenience full-list skeleton that feature views can drop in.
struct SkeletonList: View {
    var rows: Int = 6
    var body: some View {
        LazyVStack(spacing: 14) {
            ForEach(0..<rows, id: \.self) { _ in
                SkeletonRow()
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .accessibilityHidden(true)
    }
}
