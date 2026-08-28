import AVFoundation

/// Synthesizes and plays short percussive "click" sounds in response to key
/// presses. Sounds are generated on the fly (noise burst + tone, shaped by
/// an exponential decay envelope) rather than shipping recorded samples, so
/// the app has no external audio assets and no licensing to worry about.
final class SoundEngine {
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    private let format: AVAudioFormat
    private var bufferCache: [KeySoundCategory: [AVAudioPCMBuffer]] = [:]

    /// Variants generated per category so repeated keystrokes don't sound
    /// like a machine gun of an identical, obviously looped sample.
    private let variantsPerCategory = 4

    var volume: Float = 0.6 {
        didSet { players.forEach { $0.volume = volume } }
    }

    var style: SoundStyle = .clicky {
        didSet { regenerateBuffers() }
    }

    init(voiceCount: Int = 8) {
        format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!

        for _ in 0..<voiceCount {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            player.volume = volume
            players.append(player)
        }

        do {
            try engine.start()
        } catch {
            NSLog("Klack: failed to start audio engine: \(error)")
        }

        regenerateBuffers()
    }

    func play(_ category: KeySoundCategory) {
        guard let buffers = bufferCache[category], !buffers.isEmpty else { return }
        let buffer = buffers.randomElement()!

        let player = players[nextPlayerIndex]
        nextPlayerIndex = (nextPlayerIndex + 1) % players.count

        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        player.play()
    }

    private func regenerateBuffers() {
        var cache: [KeySoundCategory: [AVAudioPCMBuffer]] = [:]
        for category in KeySoundCategory.allCases {
            cache[category] = (0..<variantsPerCategory).map { _ in makeBuffer(for: category) }
        }
        bufferCache = cache
    }

    private func makeBuffer(for category: KeySoundCategory) -> AVAudioPCMBuffer {
        let params = style.parameters(for: category)
        let sampleRate = format.sampleRate
        let frameCount = AVAudioFrameCount(sampleRate * params.duration)

        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount

        let data = buffer.floatChannelData![0]
        // Small per-variant randomization so identical categories still vary.
        let toneJitter = Double.random(in: 0.92...1.08)
        let tone = params.tone * toneJitter

        for frame in 0..<Int(frameCount) {
            let t = Double(frame) / sampleRate
            let envelope = exp(-t * params.decay)
            let noise = Double.random(in: -1...1)
            let tonal = sin(2 * Double.pi * tone * t)
            let sample = (noise * params.noiseMix + tonal * (1 - params.noiseMix)) * envelope
            data[frame] = Float(sample * params.gain)
        }

        return buffer
    }
}
