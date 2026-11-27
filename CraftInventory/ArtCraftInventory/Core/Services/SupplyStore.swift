import Foundation

/// Single source of truth for CraftStock inventory data, stock movement logs, and CSV exports.
@MainActor
final class SupplyStore: ObservableObject {
    @Published private(set) var supplies: [Supply] = []
    @Published private(set) var monthlyStats: [MonthlyStockStat] = MonthlyStockSample.baseline
    @Published private(set) var activities: [StockActivity] = []
    @Published var errorMessage: String?

    private let repository: SupplyRepository
    private let defaults: UserDefaults
    private let isPreviewStore: Bool
    private static let seededKey = "hasSeededCraftStockSupplies"
    private static let activitiesFileName = "craftstock_activities.json"

    init(
        repository: SupplyRepository = FileSupplyRepository(),
        defaults: UserDefaults = .standard,
        seedSampleData: Bool = true,
        isPreviewStore: Bool = false
    ) {
        self.repository = repository
        self.defaults = defaults
        self.isPreviewStore = isPreviewStore
        loadFromRepository()
        if !isPreviewStore {
            loadActivities()
        }

        if seedSampleData && supplies.isEmpty && !defaults.bool(forKey: Self.seededKey) {
            supplies = SampleData.supplies
            defaults.set(true, forKey: Self.seededKey)
            persist()
        }
    }

    func supply(withID id: UUID) -> Supply? {
        supplies.first { $0.id == id }
    }

    func add(_ supply: Supply) {
        supplies.insert(supply, at: 0)
        if supply.quantity > 0, let lastIndex = monthlyStats.indices.last {
            monthlyStats[lastIndex].stockIn += supply.quantity
        }
        recordActivity(
            supplyName: supply.name,
            kind: .added,
            delta: supply.quantity,
            resultingQuantity: supply.quantity
        )
        persist()
    }

    func update(_ supply: Supply) {
        guard let index = supplies.firstIndex(where: { $0.id == supply.id }) else { return }
        var updated = supply
        updated.updatedAt = Date()
        supplies[index] = updated
        persist()
    }

    func adjustStock(for id: UUID, delta: Int) {
        guard delta != 0, let index = supplies.firstIndex(where: { $0.id == id }) else { return }
        var updated = supplies[index]
        let newQuantity = max(0, updated.quantity + delta)
        let actualDelta = newQuantity - updated.quantity
        guard actualDelta != 0 else { return }

        updated.quantity = newQuantity
        updated.stockStatus = Supply.resolvedStatus(quantity: newQuantity, minimumStock: updated.minimumStock)
        if actualDelta > 0 {
            updated.stockInTotal += actualDelta
            if let lastIndex = monthlyStats.indices.last {
                monthlyStats[lastIndex].stockIn += actualDelta
            }
            recordActivity(
                supplyName: updated.name,
                kind: .stockIn,
                delta: actualDelta,
                resultingQuantity: newQuantity
            )
        } else {
            updated.stockOutTotal += abs(actualDelta)
            if let lastIndex = monthlyStats.indices.last {
                monthlyStats[lastIndex].stockOut += abs(actualDelta)
            }
            recordActivity(
                supplyName: updated.name,
                kind: .stockOut,
                delta: actualDelta,
                resultingQuantity: newQuantity
            )
        }
        updated.updatedAt = Date()
        supplies[index] = updated
        persist()
    }

    func delete(id: UUID) {
        if let existing = supplies.first(where: { $0.id == id }) {
            recordActivity(
                supplyName: existing.name,
                kind: .removed,
                delta: existing.quantity,
                resultingQuantity: 0
            )
        }
        supplies.removeAll { $0.id == id }
        persist()
    }

    func clearActivities() {
        activities.removeAll()
        persistActivities()
    }

    func resetToSampleCatalog() {
        supplies = SampleData.supplies
        monthlyStats = MonthlyStockSample.baseline
        activities.removeAll()
        defaults.set(true, forKey: Self.seededKey)
        persist()
        persistActivities()
    }

    // MARK: - CSV Exports

    func inventoryCSV() -> String {
        var lines = ["Name,Category,SKU,Quantity,Min Stock,Unit Price,Total Value,Status,Storage Location"]
        for item in supplies {
            let row = [
                csvEscape(item.name),
                csvEscape(item.category.rawValue),
                csvEscape(item.colorCode),
                "\(item.quantity)",
                "\(item.minimumStock)",
                String(format: "%.2f", item.unitPrice),
                String(format: "%.2f", item.totalValue),
                csvEscape(item.stockStatus.rawValue),
                csvEscape(item.storageLocation)
            ].joined(separator: ",")
            lines.append(row)
        }
        return lines.joined(separator: "\n")
    }

    func restockSummaryText() -> String {
        let lowItems = supplies
            .filter { $0.quantity <= $0.minimumStock }
            .sorted { $0.quantity < $1.quantity }

        guard !lowItems.isEmpty else {
            return "CraftStock Restock Report: All products are currently above minimum stock."
        }

        var lines = ["CraftStock Restock Order List:"]
        for item in lowItems {
            let suggestedOrder = max(1, item.minimumStock * 2 - item.quantity)
            lines.append("• \(item.name) (\(item.category.rawValue)) — \(item.quantity) left (Min \(item.minimumStock)) → Order +\(suggestedOrder)")
        }
        return lines.joined(separator: "\n")
    }

    private func csvEscape(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }

    // MARK: - Activity Persistence

    private func recordActivity(
        supplyName: String,
        kind: StockActivityKind,
        delta: Int,
        resultingQuantity: Int
    ) {
        let entry = StockActivity(
            supplyName: supplyName,
            kind: kind,
            delta: delta,
            resultingQuantity: resultingQuantity
        )
        activities.insert(entry, at: 0)
        if activities.count > 40 {
            activities = Array(activities.prefix(40))
        }
        persistActivities()
    }

    private var activitiesURL: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        return dir.appendingPathComponent(Self.activitiesFileName)
    }

    private func loadActivities() {
        guard let url = activitiesURL,
              let data = try? Data(contentsOf: url) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([StockActivity].self, from: data) {
            activities = decoded
        }
    }

    private func persistActivities() {
        guard !isPreviewStore, let url = activitiesURL else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(activities) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    // MARK: - Persistence

    private func loadFromRepository() {
        do {
            supplies = try repository.load()
        } catch {
            supplies = []
            errorMessage = "Your saved supplies could not be loaded."
        }
    }

    private func persist() {
        do {
            try repository.save(supplies)
        } catch {
            errorMessage = "Your changes could not be saved. Please try again."
        }
    }
}

extension SupplyStore {
    /// Pre-filled in-memory store for previews.
    static var preview: SupplyStore {
        SupplyStore(
            repository: InMemorySupplyRepository(supplies: SampleData.supplies),
            defaults: UserDefaults(suiteName: "preview") ?? .standard,
            seedSampleData: false,
            isPreviewStore: true
        )
    }
}
