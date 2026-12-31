import SwiftUI

@main
struct SolvarraApp: App {
    @StateObject private var vm = GameViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(vm: vm)
                .preferredColorScheme(.dark)
                .environment(\.layoutDirection, L10n.isRTL ? .rightToLeft : .leftToRight)
                .onAppear { vm.start() }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .background, .inactive:
                        vm.onBackground()
                    case .active:
                        vm.onForeground()
                    @unknown default:
                        break
                    }
                }
        }
    }
}
