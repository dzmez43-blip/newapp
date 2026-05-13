//  InsightsView.swift
//  Lumen

import SwiftUI
import Charts

struct InsightsView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var journal: JournalService
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var purchase: MockPurchaseService
    @StateObject private var vm = InsightsViewModel()

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 18) {
                AsyncContent(
                    state: vm.state,
                    onRetry: { vm.load() },
                    emptyTitle: "No insights yet",
                    emptyMessage: "Log a few entries and your trends will show up here.",
                    emptyImage: "chart.line.uptrend.xyaxis",
                    emptyAction: ("Write entry", { router.push(.composeEntry(nil), on: .journal); router.switchTab(.journal) })
                ) { snap in
                    summaryCards(snap)
                    moodCard(snap)
                    tagsCard(snap)
                    if !purchase.isPremium { aiCard }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle("Insights")
        .navigationBarTitleDisplayMode(.large)
        .task {
            vm.bind(journal)
            vm.load()
        }
        .onDisappear { vm.cancel() }
        .refreshable { vm.load() }
    }

    // MARK: - Sections

    private func summaryCards(_ snap: InsightsSnapshot) -> some View {
        HStack(spacing: 12) {
            stat(value: "\(snap.totalEntries)",
                 label: "Entries",
                 system: "book.closed.fill",
                 metric: "entries")
            stat(value: String(format: "%.1f", snap.avgMood),
                 label: "Avg mood",
                 system: "chart.bar.fill",
                 metric: "mood")
            stat(
                value: snap.bestDay.map { $0.formatted(.dateTime.month(.abbreviated).day()) } ?? "—",
                label: "Best day",
                system: "sun.max.fill",
                metric: "best-day")
        }
    }

    private func stat(value: String, label: String, system: String, metric: String) -> some View {
        Button {
            Haptics.play(.selection)
            router.push(.insightsDetail(metric: metric), on: .insights)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: system).foregroundStyle(theme.accent)
                Text(value)
                    .font(LumenFont.title)
                    .foregroundStyle(theme.textPrimary)
                Text(label)
                    .font(LumenFont.caption)
                    .foregroundStyle(theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(theme.bgElevated)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(theme.separator, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.pressable(scale: 0.97, haptic: .selection))
        .accessibilityLabel("\(label) \(value)")
    }

    @ViewBuilder
    private func moodCard(_ snap: InsightsSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mood — last 14 days")
                .font(LumenFont.headline)
                .foregroundStyle(theme.textPrimary)

            Chart(snap.mood) { point in
                AreaMark(
                    x: .value("Day", point.date),
                    y: .value("Mood", point.avgScore == 0 ? 0 : point.avgScore)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(theme.accent.opacity(0.18))

                LineMark(
                    x: .value("Day", point.date),
                    y: .value("Mood", point.avgScore == 0 ? 0 : point.avgScore)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(theme.accent)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))

                PointMark(
                    x: .value("Day", point.date),
                    y: .value("Mood", point.avgScore == 0 ? 0 : point.avgScore)
                )
                .symbolSize(point.count > 0 ? 60 : 0)
                .foregroundStyle(theme.accent)
            }
            .chartYScale(domain: 0...5)
            .chartYAxis {
                AxisMarks(values: [1, 2, 3, 4, 5]) { _ in
                    AxisGridLine().foregroundStyle(theme.separator)
                    AxisValueLabel().foregroundStyle(theme.textTertiary)
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 3)) { _ in
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                        .foregroundStyle(theme.textTertiary)
                }
            }
            .frame(height: 180)
        }
        .padding(16)
        .glass()
    }

    @ViewBuilder
    private func tagsCard(_ snap: InsightsSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Top tags")
                .font(LumenFont.headline)
                .foregroundStyle(theme.textPrimary)

            if snap.tags.isEmpty {
                Text("Tag your entries to see patterns here.")
                    .font(LumenFont.body)
                    .foregroundStyle(theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Chart(snap.tags) { tag in
                    BarMark(
                        x: .value("Count", tag.count),
                        y: .value("Tag", "#\(tag.id)")
                    )
                    .foregroundStyle(theme.accent)
                    .cornerRadius(6)
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisGridLine().foregroundStyle(theme.separator)
                        AxisValueLabel().foregroundStyle(theme.textTertiary)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisValueLabel().foregroundStyle(theme.textPrimary)
                    }
                }
                .frame(height: CGFloat(40 * snap.tags.count + 20))
            }
        }
        .padding(16)
        .glass()
    }

    private var aiCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles").foregroundStyle(theme.accent)
                Text("AI weekly summary")
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
            }
            Text("Get a written reflection of your week — themes, wins, and where you stalled. Premium only.")
                .font(LumenFont.body)
                .foregroundStyle(theme.textSecondary)

            PrimaryButton("Unlock with Premium", kind: .tinted) {
                router.presentPaywall = true
            }
        }
        .padding(16)
        .glass()
    }
}
