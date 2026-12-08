import SwiftUI

@main
struct DNSFilmeApp: App {
    @StateObject private var viewModel = BrowserViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            BrowserScreen(viewModel: viewModel)
                .preferredColorScheme(.dark)
                .onAppear {
                    MediaAudioSessionManager.shared.configureForPlayback()
                    viewModel.showInstagramPrompt = true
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
