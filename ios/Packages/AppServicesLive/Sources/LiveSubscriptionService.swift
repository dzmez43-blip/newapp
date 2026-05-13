import Foundation
import AppCore
import AppServices
import RevenueCat

public final class LiveSubscriptionService: NSObject, SubscriptionService, PurchasesDelegate, @unchecked Sendable {
    /// Identifier of the entitlement we gate Pro features on. Must match the
    /// entitlement configured in the RevenueCat dashboard.
    public static let entitlementIdentifier = "pro"

    private let purchases: Purchases
    private let broadcaster = StatusBroadcaster()
    private let stateLock = NSLock()
    private var latest: SubscriptionStatus = .free

    public init(purchases: Purchases = .shared) {
        self.purchases = purchases
        super.init()
        purchases.delegate = self

        Task {
            // Seed initial state from cached customer info on launch.
            if let info = try? await purchases.customerInfo() {
                self.handle(customerInfo: info)
            }
        }
    }

    public var status: AsyncStream<SubscriptionStatus> { broadcaster.subscribe() }

    public var currentStatus: SubscriptionStatus {
        get async {
            stateLock.lock(); defer { stateLock.unlock() }
            return latest
        }
    }

    public func offerings() async throws -> [SubscriptionOffering] {
        do {
            let raw = try await purchases.offerings()
            guard let current = raw.current else { return [] }
            return current.availablePackages.compactMap(Self.makeOffering(from:))
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func purchase(_ offering: SubscriptionOffering) async throws -> SubscriptionStatus {
        do {
            let raw = try await purchases.offerings()
            guard
                let pkg = raw.current?.availablePackages.first(where: { $0.identifier == offering.id.raw })
            else {
                throw DomainError.notFound
            }
            let result = try await purchases.purchase(package: pkg)
            if result.userCancelled { throw DomainError.cancelled }
            handle(customerInfo: result.customerInfo)
            stateLock.lock(); defer { stateLock.unlock() }
            return latest
        } catch let error as DomainError {
            throw error
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func restore() async throws -> SubscriptionStatus {
        do {
            let info = try await purchases.restorePurchases()
            handle(customerInfo: info)
            stateLock.lock(); defer { stateLock.unlock() }
            return latest
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func setUser(_ userId: User.ID?) async {
        do {
            if let userId {
                _ = try await purchases.logIn(userId.raw)
            } else {
                _ = try await purchases.logOut()
            }
            // Re-pull customer info after identity change.
            if let info = try? await purchases.customerInfo() {
                handle(customerInfo: info)
            }
        } catch {
            // Swallow: identity change errors are not fatal to the app.
        }
    }

    // MARK: - PurchasesDelegate

    public func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        handle(customerInfo: customerInfo)
    }

    // MARK: - private

    private func handle(customerInfo: CustomerInfo) {
        let entitlement = customerInfo.entitlements[Self.entitlementIdentifier]
        let next: SubscriptionStatus
        if let entitlement, entitlement.isActive {
            next = SubscriptionStatus(
                tier: Self.tier(from: entitlement.productIdentifier),
                expiresAt: entitlement.expirationDate,
                isInTrial: entitlement.periodType == .trial,
                willRenew: entitlement.willRenew
            )
        } else {
            next = .free
        }
        stateLock.lock(); latest = next; stateLock.unlock()
        broadcaster.send(next)
    }

    private static func tier(from productIdentifier: String) -> SubscriptionTier {
        let p = productIdentifier.lowercased()
        if p.contains("lifetime") { return .proLifetime }
        if p.contains("annual") || p.contains("yearly") { return .proAnnual }
        if p.contains("month") { return .proMonthly }
        return .proMonthly
    }

    private static func makeOffering(from package: Package) -> SubscriptionOffering? {
        let tier = Self.tier(from: package.storeProduct.productIdentifier)
        return SubscriptionOffering(
            id: SubscriptionOffering.ID(package.identifier),
            tier: tier,
            displayName: package.storeProduct.localizedTitle,
            localizedPrice: package.storeProduct.localizedPriceString,
            pricePerPeriodNote: package.storeProduct.subscriptionPeriod?.localizedDescription,
            trialDays: package.storeProduct.introductoryDiscount?.numberOfPeriods
        )
    }
}

private final class StatusBroadcaster: @unchecked Sendable {
    private struct Subscriber {
        let id: UUID
        let continuation: AsyncStream<SubscriptionStatus>.Continuation
    }
    private let lock = NSLock()
    private var subscribers: [Subscriber] = []
    private var lastValue: SubscriptionStatus = .free

    func subscribe() -> AsyncStream<SubscriptionStatus> {
        AsyncStream { continuation in
            let sub = Subscriber(id: UUID(), continuation: continuation)
            lock.lock(); subscribers.append(sub); let replay = lastValue; lock.unlock()
            continuation.yield(replay)
            continuation.onTermination = { [weak self] _ in
                guard let self else { return }
                self.lock.lock()
                self.subscribers.removeAll { $0.id == sub.id }
                self.lock.unlock()
            }
        }
    }

    func send(_ value: SubscriptionStatus) {
        lock.lock(); lastValue = value; let snapshot = subscribers; lock.unlock()
        for sub in snapshot { sub.continuation.yield(value) }
    }
}

private extension SubscriptionPeriod {
    var localizedDescription: String {
        switch unit {
        case .day:   return "per \(value) day\(value > 1 ? "s" : "")"
        case .week:  return "per \(value) week\(value > 1 ? "s" : "")"
        case .month: return value == 1 ? "per month" : "per \(value) months"
        case .year:  return value == 1 ? "per year"  : "per \(value) years"
        @unknown default: return ""
        }
    }
}
