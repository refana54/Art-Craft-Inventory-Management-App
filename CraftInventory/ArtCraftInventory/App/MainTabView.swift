import SwiftUI

struct MainTabView: View {
    @ObservedObject var store: SupplyStore
    @ObservedObject var auth: AuthViewModel

    @State private var selectedTab: AppTab = .home
    @State private var triggerInventorySearch = false
    @State private var triggerLowStockFilter = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    DashboardView(
                        store: store,
                        onSearchTap: {
                            selectedTab = .inventory
                            triggerInventorySearch = true
                        },
                        onProfileTap: {
                            selectedTab = .profile
                        },
                        onViewLowStockTap: {
                            selectedTab = .inventory
                            triggerLowStockFilter = true
                        }
                    )
                case .inventory:
                    SupplyListView(
                        store: store,
                        focusSearchTrigger: $triggerInventorySearch,
                        presetLowStockTrigger: $triggerLowStockFilter
                    )
                case .stock:
                    StockManagementView(store: store)
                case .reports:
                    ReportsView(store: store)
                case .profile:
                    SettingsView(auth: auth, store: store)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            FloatingTabBar(selection: $selectedTab)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .alert(
            "Storage Notice",
            isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
    }
}

#Preview {
    MainTabView(store: .preview, auth: AuthViewModel())
}
