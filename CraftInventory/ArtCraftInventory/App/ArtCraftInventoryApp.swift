import SwiftUI

@main
struct ArtCraftInventoryApp: App {
    @StateObject private var store = SupplyStore()
    @StateObject private var auth = AuthViewModel()

    var body: some Scene {
        WindowGroup {
            RootView(store: store, auth: auth)
        }
    }
}
