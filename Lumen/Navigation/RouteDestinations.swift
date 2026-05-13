//  RouteDestinations.swift
//  Lumen
//
//  Central switch that turns a Route into a SwiftUI view. Used by every
//  per-tab NavigationStack so there are NO orphan screens.

import SwiftUI

struct RouteDestinations: ViewModifier {
    func body(content: Content) -> some View {
        content
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .journalEntry(let id):
                    JournalEntryView(entryId: id)

                case .composeEntry(let id):
                    JournalComposeView(editingId: id)

                case .insightsDetail(let metric):
                    InsightDetailView(metric: metric)

                case .admin:
                    AdminView()

                case .appearance:
                    AppearanceView()

                case .about:
                    AboutView()
                }
            }
    }
}

extension View {
    func routeDestinations() -> some View {
        modifier(RouteDestinations())
    }
}
