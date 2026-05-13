//  InsightDetailView.swift
//  Lumen
//
//  Drill-down screen for an individual insight metric. Reachable via:
//  - tapping a stat card on InsightsView
//  - deep link: lumen://insights/<metric>

import SwiftUI

struct InsightDetailView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var journal: JournalService
    @StateObject private var vm = InsightsViewModel()

    let metric: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                AsyncContent(
                    state: vm.state,
                    onRetry: { vm.load() },
                    emptyTitle: "Nothing to see here",
                    emptyMessage: "Log entries to populate this metric.",
                    emptyImage: "chart.bar"
                ) { snap in
                    metricBody(snap)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            vm.bind(journal)
            vm.load()
        }
        .onDisappear { vm.cancel() }
    }

    private var title: String {
        switch metric.lowercased() {
        case "mood":      return "Mood"
        case "best-day":  return "Best day"
        case "entries":   return "Entries"
        default:          return metric.capitalized
        }
    }

    @ViewBuilder
    private func metricBody(_ snap: InsightsSnapshot) -> some View {
        switch metric.lowercased() {
        case "entries":
            statCard(
                value: "\(snap.totalEntries)",
                detail: "Total journal entries you've written so far."
            )
        case "mood":
            statCard(
                value: String(format: "%.2f / 5", snap.avgMood),
                detail: "Average mood score across all entries."
            )
        case "best-day":
            statCard(
                value: snap.bestDay.map { $0.formatted(date: .complete, time: .omitted) } ?? "—",
                detail: "The day in the last 14 with your highest average mood."
            )
        default:
            statCard(value: metric, detail: "Detailed view for this metric isn't built out yet.")
        }
    }

    private func statCard(value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(value)
                .font(LumenFont.largeTitle)
                .foregroundStyle(theme.textPrimary)
            Text(detail)
                .font(LumenFont.body)
                .foregroundStyle(theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glass()
    }
}
