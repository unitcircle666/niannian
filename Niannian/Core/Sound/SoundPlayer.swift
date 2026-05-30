import AVFoundation

/// 单例音效播放器。按动作播放内置音；AVAudioSession 用 .ambient，
/// 因此自动遵循系统静音键（静音时不响），无需独立开关。
@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()
    private var player: AVAudioPlayer?

    private init() {}

    /// 播放某个动作对应的内置音。资源缺失或会话异常时静默跳过，不影响主流程。
    func play(_ sound: AppSound) {
        guard let url = Bundle.main.url(forResource: sound.fileName, withExtension: "caf") else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            player?.play()
        } catch {
            // 静默失败 — 音效非关键路径
        }
    }
}
