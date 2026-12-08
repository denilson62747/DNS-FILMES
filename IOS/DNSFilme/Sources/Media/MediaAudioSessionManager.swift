import AVFoundation
import AVKit
import Foundation

@MainActor
final class MediaAudioSessionManager {
    static let shared = MediaAudioSessionManager()

    private var interruptionObserver: NSObjectProtocol?

    var isSystemPictureInPictureSupported: Bool {
        AVPictureInPictureController.isPictureInPictureSupported()
    }

    private init() {
        registerInterruptionObserver()
    }

    func configureForPlayback() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playback,
                mode: .moviePlayback,
                options: [.allowAirPlay]
            )
            try session.setActive(true)
        } catch {
            // Audio session configuration can fail silently in restricted states; WebKit handles fallback.
        }
    }

    func deactivateIfIdle() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func registerInterruptionObserver() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard let userInfo = notification.userInfo,
                  let rawType = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: rawType) else {
                return
            }

            if type == .ended {
                let optionsRaw = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsRaw)
                if options.contains(.shouldResume) {
                    Task { @MainActor in
                        self?.configureForPlayback()
                    }
                }
            }
        }
    }
}
