import Foundation

/// A single art or craft material tracked in the CraftStock inventory.
struct Supply: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var category: SupplyCategory
    var storageLocation: String
    var purchaseDate: Date
    var brand: String
    var shade: String
    var colorCode: String
    /// Hex string (RRGGBB) used to render a colour swatch and thumbnail accent.
    var swatchHex: String
    var usageNotes: String
    var stockStatus: StockStatus
    var quantity: Int
    var minimumStock: Int
    var unitPrice: Double
    var stockInTotal: Int
    var stockOutTotal: Int
    let createdAt: Date
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name, category, storageLocation, purchaseDate, brand, shade, colorCode
        case swatchHex, usageNotes, stockStatus, quantity, minimumStock, unitPrice
        case stockInTotal, stockOutTotal, createdAt, updatedAt
    }

    init(
        id: UUID = UUID(),
        name: String,
        category: SupplyCategory,
        storageLocation: String,
        purchaseDate: Date = Date(),
        brand: String = "",
        shade: String = "",
        colorCode: String = "",
        swatchHex: String = "5B4DF0",
        usageNotes: String = "",
        stockStatus: StockStatus = .inStock,
        quantity: Int = 12,
        minimumStock: Int = 8,
        unitPrice: Double = 12.00,
        stockInTotal: Int = 16,
        stockOutTotal: Int = 4,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.storageLocation = storageLocation
        self.purchaseDate = purchaseDate
        self.brand = brand
        self.shade = shade
        self.colorCode = colorCode
        self.swatchHex = swatchHex
        self.usageNotes = usageNotes
        self.stockStatus = stockStatus
        self.quantity = max(0, quantity)
        self.minimumStock = max(0, minimumStock)
        self.unitPrice = max(0, unitPrice)
        self.stockInTotal = max(0, stockInTotal)
        self.stockOutTotal = max(0, stockOutTotal)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        category = try container.decode(SupplyCategory.self, forKey: .category)
        storageLocation = try container.decode(String.self, forKey: .storageLocation)
        purchaseDate = try container.decode(Date.self, forKey: .purchaseDate)
        brand = try container.decodeIfPresent(String.self, forKey: .brand) ?? ""
        shade = try container.decodeIfPresent(String.self, forKey: .shade) ?? ""
        colorCode = try container.decodeIfPresent(String.self, forKey: .colorCode) ?? ""
        swatchHex = try container.decodeIfPresent(String.self, forKey: .swatchHex) ?? "5B4DF0"
        usageNotes = try container.decodeIfPresent(String.self, forKey: .usageNotes) ?? ""
        stockStatus = try container.decodeIfPresent(StockStatus.self, forKey: .stockStatus) ?? .inStock
        quantity = try container.decodeIfPresent(Int.self, forKey: .quantity) ?? (stockStatus == .outOfStock ? 0 : (stockStatus == .lowStock ? 4 : 15))
        minimumStock = try container.decodeIfPresent(Int.self, forKey: .minimumStock) ?? 8
        unitPrice = try container.decodeIfPresent(Double.self, forKey: .unitPrice) ?? 12.00
        stockInTotal = try container.decodeIfPresent(Int.self, forKey: .stockInTotal) ?? 16
        stockOutTotal = try container.decodeIfPresent(Int.self, forKey: .stockOutTotal) ?? 4
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }
}

extension Supply {
    var totalValue: Double {
        Double(quantity) * unitPrice
    }

    /// Computes consistent status from numeric quantity & minimum threshold.
    static func resolvedStatus(quantity: Int, minimumStock: Int) -> StockStatus {
        if quantity <= 0 { return .outOfStock }
        if quantity <= minimumStock { return .lowStock }
        return .inStock
    }

    /// Case-insensitive match against name, shade, brand, category and colour code.
    func matches(searchQuery query: String) -> Bool {
        [name, shade, brand, colorCode, category.rawValue].contains {
            $0.localizedCaseInsensitiveContains(query)
        }
    }
}
