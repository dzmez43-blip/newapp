//  DeepLink.swift
//  Lumen
//
//  URL scheme: lumen://
//   - lumen://journal              -> Journal tab
//   - lumen://journal/<uuid>       -> Journal tab, push entry detail
//   - lumen://compose              -> Journal tab, present composer
//   - lumen://insights             -> Insights tab
//   - lumen://insights/<metric>    -> Insights tab, push metric detail
//   - lumen://paywall              -> Present paywall sheet
//   - lumen://admin                -> Profile tab, push admin (locked screen)

import Foundation

enum DeepLink {
    case journalList
    case journalEntry(UUID)
    case compose
    case insights
    case insightsMetric(String)
    case paywall
    case admin

    init?(url: URL) {
        guard url.scheme?.lowercased() == "lumen" else { return nil }
        let host = url.host?.lowercased() ?? ""
        let path = url.pathComponents.filter { $0 != "/" }

        switch host {
        case "journal":
            if path.isEmpty {
                self = .journalList
            } else if let id = UUID(uuidString: path[0]) {
                self = .journalEntry(id)
            } else {
                return nil
            }
        case "compose":
            self = .compose
        case "insights":
            if path.isEmpty {
                self = .insights
            } else {
                self = .insightsMetric(path[0])
            }
        case "paywall":
            self = .paywall
        case "admin":
            self = .admin
        default:
            return nil
        }
    }
}

@MainActor
extension Router {
    /// Apply a deep link to the navigation state.
    func handle(_ link: DeepLink) {
        switch link {
        case .journalList:
            switchTab(.journal); popToRoot(.journal)
        case .journalEntry(let id):
            switchTab(.journal); journalPath = [.journalEntry(id)]
        case .compose:
            switchTab(.journal); journalPath = [.composeEntry(nil)]
        case .insights:
            switchTab(.insights); popToRoot(.insights)
        case .insightsMetric(let m):
            switchTab(.insights); insightsPath = [.insightsDetail(metric: m)]
        case .paywall:
            presentPaywall = true
        case .admin:
            switchTab(.profile); profilePath = [.admin]
        }
    }
}
