import SwiftUI

@main
struct DNSFilmeApp: App {
    @StateObject private var viewModel = BrowserViewModel()
    @StateObject private var authService: AuthAndRatingsService
    @Environment(\.scenePhase) private var scenePhase

    init() {
        SupabaseBootstrap.configureIfAvailable()
        _authService = StateObject(wrappedValue: AuthAndRatingsService())
    }

    var body: some Scene {
        WindowGroup {
            BrowserScreen(viewModel: viewModel, authService: authService)
                .preferredColorScheme(.dark)
                .onAppear {
                    MediaAudioSessionManager.shared.configureForPlayback()
                    viewModel.showInstagramPrompt = true
                }
                .onOpenURL { url in
                    Task {
                        await authService.handleIncomingURL(url)
                    }
                }
        }
        .onChange(of: scenePhase) { newPhase in
            switch newPhase {
            case .background:
                viewModel.onAppBackgrounded()
            case .active:
                MediaAudioSessionManager.shared.configureForPlayback()
                viewModel.onAppForegrounded()
            default:
                break
            }
        }
    }
}
