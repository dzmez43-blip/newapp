//  Router.swift
//  Lumen
//
//  Per-tab NavigationStack path. Centralises the route enum so deep links and
//  in-app navigation use the same destinations.

import SwiftUI
import Combine

/// All push-style destinations in the app. NavigationLink(value:) uses these.
enum Route: Hashable {
    case journalEntry(UUID)
    case composeEntry(UUID?)        // nil = new draft
    case insightsDetail(metric: String)
    case admin
    case appearance
    case about
}

/// Which tab is currently selected.
enum AppTab: Hashable, CaseIterable {
    case today, journal, insights, profile

    var title: String {
        switch self {
        case .today:    return "Today"
        case .journal:  return "Journal"
        case .insights: return "Insights"
        case .profile:  return "Profile"
        }
    }

    var systemImage: String {
        switch self {
        case .today:    return "sun.max"
        case .journal:  return "book.closed"
        case .insights: return "chart.bar.xaxis"
        case .profile:  return "person.crop.circle"
        }
    }
}

@MainActor
final class Router: ObservableObject {
    @Published var selectedTab: AppTab = .today

    @Published var todayPath:    [Route] = []
    @Published var journalPath:  [Route] = []
    @Published var insightsPath: [Route] = []
    @Published var profilePath:  [Route] = []

    /// Sheet presentation of the paywall — surfaced from anywhere.
    @Published var presentPaywall: Bool = false

    func push(_ route: Route, on tab: AppTab? = nil) {
        let target = tab ?? selectedTab
        switch target {
        case .today:    todayPath.append(route)
        case .journal:  journalPath.append(route)
        case .insights: insightsPath.append(route)
        case .profile:  profilePath.append(route)
        }
    }

    func popToRoot(_ tab: AppTab? = nil) {
        let target = tab ?? selectedTab
        switch target {
        case .today:    todayPath.removeAll()
        case .journal:  journalPath.removeAll()
        case .insights: insightsPath.removeAll()
        case .profile:  profilePath.removeAll()
        }
    }

    func switchTab(_ tab: AppTab) {
        selectedTab = tab
    }
}
