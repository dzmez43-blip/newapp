//  KeychainStore.swift
//  Lumen
//
//  Thin wrapper over Security.framework. The ONLY place secrets live.
//  Stripe + RevenueCat keys MUST be stored here, never in UserDefaults.

import Foundation
#if canImport(Security)
import Security
#endif

enum KeychainKey: String, CaseIterable {
    case stripePublishableKey = "lumen.stripe.publishable"
    case stripeSecretKey      = "lumen.stripe.secret"
    case revenueCatKey        = "lumen.revenuecat.key"
}

enum KeychainError: LocalizedError {
    case osStatus(OSStatus)
    case unexpectedData

    var errorDescription: String? {
        switch self {
        case .osStatus(let s):    return "Keychain error \(s)"
        case .unexpectedData:     return "Keychain returned unexpected data"
        }
    }
}

protocol KeychainStoring {
    func set(_ value: String?, for key: KeychainKey) throws
    func get(_ key: KeychainKey) -> String?
    func remove(_ key: KeychainKey) throws
}

final class KeychainStore: KeychainStoring {
    static let shared = KeychainStore()
    private let service: String
    private init(service: String = "app.lumen.keys") {
        self.service = service
    }

    func set(_ value: String?, for key: KeychainKey) throws {
        guard let value, !value.isEmpty else {
            try remove(key); return
        }
        let data = Data(value.utf8)

        #if canImport(Security)
        let query: [String: Any] = [
            kSecClass as String:        kSecClassGenericPassword,
            kSecAttrService as String:  service,
            kSecAttrAccount as String:  key.rawValue
        ]
        let attrs: [String: Any] = [
            kSecValueData as String:    data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let status = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
        switch status {
        case errSecSuccess:
            return
        case errSecItemNotFound:
            var insert = query
            for (k, v) in attrs { insert[k] = v }
            let addStatus = SecItemAdd(insert as CFDictionary, nil)
            guard addStatus == errSecSuccess else { throw KeychainError.osStatus(addStatus) }
        default:
            throw KeychainError.osStatus(status)
        }
        #endif
    }

    func get(_ key: KeychainKey) -> String? {
        #if canImport(Security)
        let query: [String: Any] = [
            kSecClass as String:        kSecClassGenericPassword,
            kSecAttrService as String:  service,
            kSecAttrAccount as String:  key.rawValue,
            kSecReturnData as String:   true,
            kSecMatchLimit as String:   kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let str = String(data: data, encoding: .utf8)
        else { return nil }
        return str
        #else
        return nil
        #endif
    }

    func remove(_ key: KeychainKey) throws {
        #if canImport(Security)
        let query: [String: Any] = [
            kSecClass as String:        kSecClassGenericPassword,
            kSecAttrService as String:  service,
            kSecAttrAccount as String:  key.rawValue
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.osStatus(status)
        }
        #endif
    }
}
