import AVFoundation
import UIKit

/// The noises of the game, from the files of `Resources/Sounds`: a copy of `sound/`, whose README tells when each is
/// heard and how loud. They are quiet when the phone is, mix with the
/// music the player listens to, and no level needs them.
final class Sounds {
    enum Name: String, CaseIterable {
        case press, step, win, fail, skip, token, achievement, hint, menu

        var volume: Float {
            switch self {
            case .press, .menu: return 0.35
            case .hint: return 0.45
            case .step, .fail, .skip: return 0.5
            case .token: return 0.6
            case .win, .achievement: return 0.7
            }
        }
    }

    /// The own noises of some levels.
    enum Noise: String, CaseIterable {
        case knock = "level_38_knock", slice = "level_43_slice", drop = "level_53_drop", net = "level_60_net"
        case ring = "level_61_ring", peel = "level_63_peel", click = "level_65_click"
        /// A real cat, asleep then about to roll over; they go round, one giving way to the other.
        case purr = "level_97_purr_sleepy", purrActive = "level_97_purr_active"
        /// Goes round too, as high as its slide is short.
        case trombone = "level_8_trombone"
        case pop = "level_12_pop", whistle = "level_13_whistle", drum = "level_15_drum", cymbal = "level_15_cymbal", accordion = "level_22_accordion"
        case bell = "level_32_bell", horn = "level_37_horn", parrot = "level_52_parrot", cuckoo = "level_58_cuckoo"
        case spark = "level_66_spark", bray = "level_78_bray", tune = "level_84_tune"

        var volume: Float {
            switch self {
            case .knock: return 0.7
            case .slice, .click: return 0.5
            case .drop: return 0.4
            case .net: return 0.55
            case .ring, .peel: return 0.45
            case .purr: return 1
            case .purrActive, .bell: return 0.7
            case .trombone, .whistle, .cymbal, .horn, .bray: return 0.4
            case .drum, .pop: return 0.6
            case .accordion: return 0.35
            case .parrot: return 0.45
            case .cuckoo: return 0.55
            case .spark, .tune: return 0.3
            }
        }
    }

    static let shared = Sounds()

    /// How loud the level on screen lets each noise be, from 0 to 1; nil outside of the levels.
    var level: ((Name) -> Float)?
    /// Whether the bar sings lower, in the HARDCORE mode.
    var isLow = false

    #if DEBUG
    /// What a test listens to.
    var onPlay: ((String) -> Void)? { didSet { lastPlayed = [:] } }
    var isRunning: Bool { engine.isRunning }
    #endif

    private let store: UserDefaults
    private let engine = AVAudioEngine()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    /// Enough for what follows closely; the oldest gives way.
    private var voices: [(player: AVAudioPlayerNode, pitch: AVAudioUnitVarispeed)] = []
    private var turn = 0
    /// Apart from the voices, for no other noise to take its place.
    private let looped = Dictionary(uniqueKeysWithValues: [Noise.purr, .purrActive, .trombone].map { ($0, (player: AVAudioPlayerNode(), pitch: AVAudioUnitVarispeed())) })
    /// Those that go round, and when each was last told of.
    private(set) var looping: [Noise: CFTimeInterval] = [:]
    /// That of their files, untouched: turning them into another would leave a gap where they loop.
    private let loopFormat = AVAudioFormat(standardFormatWithSampleRate: 22_050, channels: 1)!
    private var buffers: [String: AVAudioPCMBuffer?] = [:]
    private var lastPlayed: [String: CFTimeInterval] = [:]

    init(store: UserDefaults = .standard) {
        self.store = store
        let centre = NotificationCenter.default
        // Nothing is heard once off the screen
        centre.addObserver(self, selector: #selector(hush), name: UIApplication.didEnterBackgroundNotification, object: nil)
        centre.addObserver(self, selector: #selector(hush), name: AVAudioSession.interruptionNotification, object: nil)
        centre.addObserver(self, selector: #selector(rebuilt), name: .AVAudioEngineConfigurationChange, object: engine)
    }

    /// On until the player turns it off.
    var isOn: Bool {
        get { store.object(forKey: "sound") as? Bool ?? true }
        set { store.set(newValue, forKey: "sound"); if !newValue { hush() } }
    }

    /// Heard even with the silent switch on, which is for calls: a game has the volume of the phone, and its own switch.
    /// Whoever plays music keeps it.
    static func openSession() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func play(_ name: Name, share: Float = 1, degree: Int = 0) {
        let volume = name.volume * share * (level?(name) ?? 1)
        play(file: name.rawValue, volume, degree, every: name == .step ? 0.09 : 0.04, lower: isLow && [.step, .win].contains(name) ? Hardcore.lower : 0)
    }

    /// A fall of the HARDCORE mode: a mistake, lower and shorter.
    func playFall(share: Float = 1) { play(file: Name.fail.rawValue, Name.fail.volume * share, 0, every: 0.04, lower: Hardcore.fallLower, cut: Hardcore.fallLasts) }

    func play(_ noise: Noise, share: Float = 1, degree: Int = 0) { play(file: noise.rawValue, noise.volume * share, degree, every: noise == .ring ? 0.28 : 0.09) }

    /// Keeps a noise going round, at a share of its volume: to be told again at each frame, and 0 stops it. Told
    /// nothing more, as when the level is left or frozen, it falls silent by itself. Higher or lower by some semitones.
    func loop(_ noise: Noise, share: Float, semitones: Float = 0) {
        guard isOn, share > 0, let (player, pitch) = looped[noise] else { endLoop(noise); return }
        pitch.rate = pow(2, semitones / 12)
        let isNew = looping[noise] == nil
        looping[noise] = CACurrentMediaTime()
        if !isNew { player.volume = noise.volume * share; return }
        #if DEBUG
        onPlay?(noise.rawValue)
        #endif
        if UIApplication.shared.applicationState == .active, let buffer = buffer(noise.rawValue, read), buffer.format == loopFormat, start() {
            player.volume = noise.volume * share
            player.scheduleBuffer(buffer, at: nil, options: .loops)
            player.play()
        }
        watchLoop(noise)
    }

    private func watchLoop(_ noise: Noise) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self, let toldAt = self.looping[noise] else { return }
            if CACurrentMediaTime() - toldAt > 0.15 { self.endLoop(noise) } else { self.watchLoop(noise) }
        }
    }

    private func endLoop(_ noise: Noise) {
        guard looping.removeValue(forKey: noise) != nil, let player = looped[noise]?.player, player.engine != nil else { return }
        player.stop()
    }

    /// A finger on a button.
    @objc func touched() { play(level == nil ? .menu : .press) }

    /// Which of the seven notes a bar this full sings; the eighth is that of `win`.
    static func degree(_ filled: Double) -> Int { Int(filled * 7 / 100).clamped(0, 6) }

    /// Played faster, so higher, along a major scale.
    static func rate(_ degree: Int) -> Float { pow(2, [0, 2, 4, 5, 7, 9, 11][degree.clamped(0, 6)] / 12) }

    private func play(file: String, _ volume: Float, _ degree: Int, every pause: Double, lower: Float = 0, cut: Double? = nil) {
        let now = CACurrentMediaTime()
        guard isOn, volume > 0, now - (lastPlayed[file] ?? 0) >= pause else { return }
        #if DEBUG
        onPlay?(file)
        #endif
        guard UIApplication.shared.applicationState == .active, var buffer = buffer(file), start() else { return }
        if let cut { buffer = shortened(buffer, to: cut, as: file) }
        lastPlayed[file] = now
        turn = (turn + 1) % voices.count
        let voice = voices[turn]
        voice.player.stop()
        voice.player.volume = volume
        voice.pitch.rate = Sounds.rate(degree) * pow(2, lower / 12)
        voice.player.scheduleBuffer(buffer)
        voice.player.play()
    }

    /// Its beginning, which fades away.
    private func shortened(_ whole: AVAudioPCMBuffer, to seconds: Double, as file: String) -> AVAudioPCMBuffer {
        let name = file + ".short", frames = min(whole.frameLength, AVAudioFrameCount(seconds * whole.format.sampleRate))
        if let known = buffers[name], let known { return known }
        guard let short = AVAudioPCMBuffer(pcmFormat: whole.format, frameCapacity: frames), let from = whole.floatChannelData?[0], let to = short.floatChannelData?[0] else { return whole }
        short.frameLength = frames
        for frame in 0..<Int(frames) { to[frame] = from[frame] * min(1, 2 * (1 - Float(frame) / Float(frames))) }
        buffers[name] = .some(short)
        return short
    }

    private func start() -> Bool {
        if voices.isEmpty {
            for _ in 0..<6 {
                let voice = (player: AVAudioPlayerNode(), pitch: AVAudioUnitVarispeed())
                engine.attach(voice.player)
                engine.attach(voice.pitch)
                voices.append(voice)
            }
            for one in looped.values { engine.attach(one.player); engine.attach(one.pitch) }
            connect()
        }
        if engine.isRunning { return true }
        Sounds.openSession()
        try? engine.start()
        return engine.isRunning
    }

    private func connect() {
        for voice in voices {
            engine.connect(voice.player, to: voice.pitch, format: format)
            engine.connect(voice.pitch, to: engine.mainMixerNode, format: format)
        }
        for one in looped.values {
            engine.connect(one.player, to: one.pitch, format: loopFormat)
            engine.connect(one.pitch, to: engine.mainMixerNode, format: loopFormat)
        }
        #if DEBUG && targetEnvironment(simulator)
        // Played in full, but not on the speakers of who runs the tests
        if !UserDefaults.standard.bool(forKey: "heard") { engine.mainMixerNode.outputVolume = 0 }
        #endif
    }

    /// Headphones came or went.
    @objc private func rebuilt() { DispatchQueue.main.async { if !self.voices.isEmpty { self.connect() } } }

    /// At once: the phone may put the game to sleep before anything that waits for its turn.
    @objc private func hush() {
        guard Thread.isMainThread else { DispatchQueue.main.async { self.hush() }; return }
        voices.forEach { $0.player.stop() }
        Array(looping.keys).forEach(endLoop)
        engine.pause()
        // A busy phone may not have heard it
        if engine.isRunning { engine.stop() }
    }

    /// Read once, and brought to the one format of the voices; a file that is not there makes no noise.
    private func buffer(_ file: String, _ get: ((String) -> AVAudioPCMBuffer?)? = nil) -> AVAudioPCMBuffer? {
        if let known = buffers[file] { return known }
        let read = (get ?? load)(file)
        buffers[file] = .some(read)
        return read
    }

    func read(_ file: String) -> AVAudioPCMBuffer? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "wav"), let source = try? AVAudioFile(forReading: url),
              let raw = AVAudioPCMBuffer(pcmFormat: source.processingFormat, frameCapacity: AVAudioFrameCount(source.length)),
              (try? source.read(into: raw)) != nil else { return nil }
        return raw
    }

    func load(_ file: String) -> AVAudioPCMBuffer? {
        guard let raw = read(file) else { return nil }
        if raw.format == format { return raw }
        let room = AVAudioFrameCount(Double(raw.frameLength) * format.sampleRate / raw.format.sampleRate) + 1024
        guard let converter = AVAudioConverter(from: raw.format, to: format),
              let turned = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: room) else { return nil }
        var isGiven = false
        converter.convert(to: turned, error: nil) { _, status in
            status.pointee = isGiven ? .endOfStream : .haveData
            defer { isGiven = true }
            return isGiven ? nil : raw
        }
        return turned.frameLength > 0 ? turned : nil
    }
}
