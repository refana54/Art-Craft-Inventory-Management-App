import SwiftUI

struct SupplyDetailView: View {
    @StateObject private var viewModel: SupplyDetailViewModel
    @State private var supplyBeingEdited: Supply?
    @State private var isConfirmingDelete = false
    @Environment(\.dismiss) private var dismiss
    private let store: SupplyStore

    init(store: SupplyStore, supplyID: UUID) {
        self.store = store
        _viewModel = StateObject(wrappedValue: SupplyDetailViewModel(store: store, supplyID: supplyID))
    }

    var body: some View {
        Group {
            if let supply = viewModel.supply {
                detailContent(for: supply)
            } else {
                ContentUnavailableView("Supply Removed", systemImage: "trash")
            }
        }
        .background(Theme.screenBackground)
        .navigationTitle("Product Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        supplyBeingEdited = viewModel.supply
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        isConfirmingDelete = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .disabled(viewModel.supply == nil)
                .accessibilityLabel("More actions")
            }
        }
        .sheet(item: $supplyBeingEdited) { supply in
            SupplyFormView(store: store, mode: .edit(supply))
        }
        .confirmationDialog(
            "Delete this supply?",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete Supply", role: .destructive) {
                viewModel.delete()
                dismiss()
            }
        } message: {
            Text("This permanently removes it from your inventory.")
        }
    }

    // MARK: - Content

    private func detailContent(for supply: Supply) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                header(for: supply)
                quantityCard(for: supply)
                stockCard(for: supply)
                infoCard(for: supply)
                notesCard(for: supply)

                Text("Added \(supply.createdAt.formatted(date: .abbreviated, time: .omitted)) · Updated \(supply.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            }
            .padding(16)
            .padding(.bottom, 84)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
    }

    private func header(for supply: Supply) -> some View {
        HStack(spacing: 16) {
            ProductThumbnailView(supply: supply, size: 70)

            VStack(alignment: .leading, spacing: 6) {
                Text(supply.name)
                    .font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Label(supply.category.rawValue, systemImage: supply.category.icon)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(supply.category.tint)
                StatusBadge(status: supply.stockStatus)
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
    }

    private func quantityCard(for supply: Supply) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Available Stock")
                        .font(.headline)
                    Text("Min threshold: \(supply.minimumStock) pcs • Unit price: $\(String(format: "%.2f", supply.unitPrice))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(supply.quantity) pcs")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(supply.stockStatus == .inStock ? Theme.blueAccent : supply.stockStatus.tint)
                    .contentTransition(.numericText())
            }

            HStack(spacing: 10) {
                Button {
                    store.adjustStock(for: supply.id, delta: -1)
                } label: {
                    Label("Stock Out (-1)", systemImage: "minus.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Theme.lavenderSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(supply.quantity <= 0)

                Button {
                    store.adjustStock(for: supply.id, delta: 1)
                } label: {
                    Label("Stock In (+1)", systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Theme.primaryGradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .cardStyle()
    }

    private func stockCard(for supply: Supply) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Stock Status").font(.headline)
            StatusSelector(
                selection: Binding(
                    get: { supply.stockStatus },
                    set: { viewModel.updateStatus($0) }
                )
            )
            Text("Total inventory value: $\(String(format: "%.2f", supply.totalValue))")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .cardStyle()
    }

    private func infoCard(for supply: Supply) -> some View {
        VStack(spacing: 14) {
            DetailRow(systemImage: "tag.fill", title: "Brand", value: supply.brand)
            Divider()
            DetailRow(systemImage: "paintpalette.fill", title: "Variant", value: supply.shade)
            Divider()
            DetailRow(systemImage: "number", title: "SKU Code", value: supply.colorCode)
            Divider()
            DetailRow(systemImage: "archivebox.fill", title: "Storage", value: supply.storageLocation)
            Divider()
            DetailRow(
                systemImage: "calendar",
                title: "Purchased",
                value: supply.purchaseDate.formatted(date: .abbreviated, time: .omitted)
            )
        }
        .cardStyle()
    }

    private func notesCard(for supply: Supply) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Usage Notes", systemImage: "note.text")
                .font(.headline)
            Text(supply.usageNotes.isEmpty ? "No usage notes yet. Tap Edit to add some." : supply.usageNotes)
                .foregroundStyle(supply.usageNotes.isEmpty ? .secondary : .primary)
        }
        .cardStyle()
    }
}

#Preview {
    NavigationStack {
        SupplyDetailView(store: .preview, supplyID: SampleData.supplies[1].id)
    }
}
