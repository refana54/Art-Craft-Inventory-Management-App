import SwiftUI

/// Backs both the Add and Edit screens so validation and mapping live in one place.
@MainActor
final class SupplyFormViewModel: ObservableObject {
    enum Mode {
        case add
        case edit(Supply)
    }

    @Published var name = ""
    @Published var category: SupplyCategory = .painting
    @Published var storageLocation = ""
    @Published var purchaseDate = Date()
    @Published var brand = ""
    @Published var shade = ""
    @Published var colorCode = ""
    @Published var swatchColor = Color(hex: "3B82F6")
    @Published var usageNotes = ""
    @Published var quantity = 12
    @Published var minimumStock = 8
    @Published var unitPriceText = "12.00"
    @Published var stockStatus: StockStatus = .inStock
    @Published private(set) var hasAttemptedSave = false

    let mode: Mode
    let storageSuggestions: [String]
    let swatchPresets: [String] = ["3B82F6", "8B5CF6", "EF4444", "F97316", "F59E0B", "10B981", "06B6D4", "EC4899", "6366F1", "8B5E3C", "9AA5B1", "222222"]
    private let store: SupplyStore

    init(store: SupplyStore, mode: Mode) {
        self.store = store
        self.mode = mode

        let existingZones = Set(store.supplies.map { $0.storageLocation.trimmed }).filter { !$0.isEmpty }
        let defaults: Set<String> = ["Shelf A1", "Drawer A2", "Drawer B1", "Flat File C1", "Bin D1"]
        self.storageSuggestions = Array(existingZones.union(defaults)).sorted()

        if case .edit(let supply) = mode {
            name = supply.name
            category = supply.category
            storageLocation = supply.storageLocation
            purchaseDate = supply.purchaseDate
            brand = supply.brand
            shade = supply.shade
            colorCode = supply.colorCode
            swatchColor = Color(hex: supply.swatchHex)
            usageNotes = supply.usageNotes
            quantity = supply.quantity
            minimumStock = supply.minimumStock
            unitPriceText = String(format: "%.2f", supply.unitPrice)
            stockStatus = supply.stockStatus
        }
    }

    var title: String {
        switch mode {
        case .add: return "New Product"
        case .edit: return "Edit Product"
        }
    }

    var saveButtonTitle: String {
        switch mode {
        case .add: return "Add"
        case .edit: return "Save"
        }
    }

    var nameError: String? {
        hasAttemptedSave && name.trimmed.isEmpty ? "Give your product a name." : nil
    }

    var storageError: String? {
        hasAttemptedSave && storageLocation.trimmed.isEmpty ? "Choose where this supply is stored." : nil
    }

    var parsedUnitPrice: Double {
        max(0, Double(unitPriceText.replacingOccurrences(of: ",", with: ".")) ?? 0)
    }

    var isValid: Bool {
        !name.trimmed.isEmpty && !storageLocation.trimmed.isEmpty
    }

    func syncStatusWithQuantity() {
        stockStatus = Supply.resolvedStatus(quantity: quantity, minimumStock: minimumStock)
    }

    /// Validates and persists. Returns `true` when the sheet can be dismissed.
    func save() -> Bool {
        hasAttemptedSave = true
        guard isValid else { return false }

        switch mode {
        case .add:
            store.add(
                Supply(
                    name: name.trimmed,
                    category: category,
                    storageLocation: storageLocation.trimmed,
                    purchaseDate: purchaseDate,
                    brand: brand.trimmed,
                    shade: shade.trimmed,
                    colorCode: colorCode.trimmed,
                    swatchHex: swatchColor.hexString,
                    usageNotes: usageNotes.trimmed,
                    stockStatus: stockStatus,
                    quantity: quantity,
                    minimumStock: minimumStock,
                    unitPrice: parsedUnitPrice,
                    stockInTotal: quantity,
                    stockOutTotal: 0
                )
            )
        case .edit(var supply):
            supply.name = name.trimmed
            supply.category = category
            supply.storageLocation = storageLocation.trimmed
            supply.purchaseDate = purchaseDate
            supply.brand = brand.trimmed
            supply.shade = shade.trimmed
            supply.colorCode = colorCode.trimmed
            supply.swatchHex = swatchColor.hexString
            supply.usageNotes = usageNotes.trimmed
            supply.quantity = quantity
            supply.minimumStock = minimumStock
            supply.unitPrice = parsedUnitPrice
            supply.stockStatus = stockStatus
            store.update(supply)
        }
        return true
    }
}
