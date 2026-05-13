//  TodayView.swift
//  Lumen

import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var journal: JournalService
    @EnvironmentObject private var purchase: MockPurchaseService
    @StateObject private var vm = TodayViewModel()

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 22) {
                header
                moodCard
                streakCard
                if !purchase.isPremium { upsellCard }
                recentSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.large)
        .task {
            vm.bind(journal)
            vm.load()
        }
        .onDisappear { vm.cancel() }     // performance: cancel background task
        .refreshable { vm.load() }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(greeting)
                .font(LumenFont.largeTitle)
                .foregroundStyle(theme.textPrimary)
            Text(Date().formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(LumenFont.callout)
                .foregroundStyle(theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var moodCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("How do you feel right now?")
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                if let m = vm.todayMood {
                    Image(systemName: m.symbol)
                        .foregroundStyle(theme.accent)
                }
            }

            HStack(spacing: 10) {
                ForEach(JournalEntry.Mood.allCases) { mood in
                    moodChip(mood)
                }
            }
        }
        .padding(18)
        .glass()
    }

    private func moodChip(_ mood: JournalEntry.Mood) -> some View {
        let isSelected = vm.todayMood == mood
        return Button {
            Task { await vm.quickLog(mood) }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: mood.symbol)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(isSelected ? theme.bgElevated : theme.accent)
                Text(mood.label)
                    .font(LumenFont.caption)
                    .foregroundStyle(isSelected ? theme.bgElevated : theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isSelected ? theme.accent : theme.accentSoft)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.94, haptic: .light))
        .accessibilityLabel("Log mood \(mood.label)")
    }

    private var streakCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(theme.accentSoft)
                Image(systemName: "flame.fill")
                    .foregroundStyle(theme.accent)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(vm.streak)-day streak")
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
                Text(vm.streak == 0
                     ? "Log a mood to start your streak"
                     : "Keep it going — log something today")
                    .font(LumenFont.caption)
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer()
        }
        .padding(16)
        .glass()
    }

    private var upsellCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(theme.accent)
                Text("Lumen Premium")
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
            }
            Text("Unlock AI weekly summaries, unlimited tags, and richer insights.")
                .font(LumenFont.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            PrimaryButton("See plans", kind: .filled) {
                router.presentPaywall = true
            }
        }
        .padding(18)
        .glass()
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent entries")
                    .font(LumenFont.title)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Button {
                    Haptics.play(.selection)
                    router.switchTab(.journal)
                } label: {
                    Text("See all")
                        .font(LumenFont.callout)
                        .foregroundStyle(theme.accent)
                }
                .buttonStyle(.pressable(scale: 0.95, haptic: .selection))
                .accessibilityLabel("See all entries")
            }

            AsyncContent(
                state: vm.state,
                onRetry: { vm.load() },
                emptyTitle: "No entries yet",
                emptyMessage: "Tap a mood above or write your first journal entry.",
                emptyImage: "square.and.pencil",
                emptyAction: ("Write entry", { router.push(.composeEntry(nil), on: .journal); router.switchTab(.journal) })
            ) { entries in
                LazyVStack(spacing: 12) {
                    ForEach(entries) { entry in
                        Button {
                            Haptics.play(.selection)
                            router.push(.journalEntry(entry.id), on: .journal)
                            router.switchTab(.journal)
                        } label: {
                            JournalRow(entry: entry)
                        }
                        .buttonStyle(.pressable(scale: 0.98, haptic: .selection))
                    }
                }
            }
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default:      return "Hello"
        }
    }
}
