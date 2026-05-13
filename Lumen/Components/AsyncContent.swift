//  AsyncContent.swift
//  Lumen
//
//  One container that renders the right state for any async-fetched view.
//  Guarantees every list has skeleton / empty / error+retry without copy-paste.

import SwiftUI

struct AsyncContent<Value, Loaded: View>: View {
    let state: Loadable<Value>
    let onRetry: () -> Void

    var emptyTitle: String = "Nothing here yet"
    var emptyMessage: String = "Once you have something, it'll show up here."
    var emptyImage: String = "tray"
    var emptyAction: (title: String, run: () -> Void)? = nil

    var skeleton: AnyView = AnyView(SkeletonList())
    @ViewBuilder let loaded: (Value) -> Loaded

    var body: some View {
        switch state {
        case .idle, .loading:
            skeleton

        case .loaded(let value):
            loaded(value)

        case .empty:
            EmptyState(
                systemImage: emptyImage,
                title: emptyTitle,
                message: emptyMessage,
                actionTitle: emptyAction?.title,
                action: emptyAction?.run
            )

        case .failed(let error):
            ErrorState(
                message: friendlyDescription(for: error),
                retry: onRetry
            )
        }
    }

    private func friendlyDescription(for error: Error) -> String {
        if let local = error as? LocalizedError, let desc = local.errorDescription {
            return desc
        }
        return error.localizedDescription
    }
}
