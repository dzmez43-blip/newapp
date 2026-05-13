//  AdminConfig.swift
//  Lumen
//
//  Lightweight admin settings store. Secrets go to Keychain; non-secret toggles
//  (sandbox vs production) go to UserDefaults.

import Foundation
import Combine

enum BillingEnvironment: String, CaseIterable, Identifiable, Codable {
    case sandbox, production
    var id: String { rawValue }
    var label: String { self == .sandbox ? "Sandbox" : "Production" }
}

@MainActor
final class AdminConfig: ObservableObject {
    private let keychain: KeychainStoring
    private let defaults: UserDefaults

    @Published var environment: BillingEnvironment {
        didSet { defaults.set(environment.rawValue, forKey: Self.envKey) }
    }
    @Published var isAdminUnlocked: Bool = false

    private static let envKey = "lumen.billing.env"

    init(
        keychain: KeychainStoring = KeychainStore.shared,
        defaults: UserDefaults = .standard
    ) {
        self.keychain = keychain
        self.defaults = defaults
        let raw = defaults.string(forKey: Self.envKey) ?? BillingEnvironment.sandbox.rawValue
        self.environment = BillingEnvironment(rawValue: raw) ?? .sandbox
    }

    // MARK: - Keys (read-through to Keychain)

    func key(_ key: KeychainKey) -> String { keychain.get(key) ?? "" }
    func setKey(_ value: String, for key: KeychainKey) throws {
        try keychain.set(value, for: key)
        objectWillChange.send()
    }
    func clearKey(_ key: KeychainKey) throws {
        try keychain.remove(key)
        objectWillChange.send()
    }

    /// True only when at least the RevenueCat key is configured.
    var hasRequiredKeys: Bool {
        !key(.revenueCatKey).isEmpty
    }
}
