import AVFoundation

/// Synthesizes and plays short percussive "click" sounds in response to key
/// presses. Each click is built from two layered, independently-decaying
/// parts -- a short low-pass-filtered noise "tick" (the switch actuating)
/// and a tonal "body" (the keycap/plate) -- rather than shipping recorded
/// samples, so the app has no external audio assets and no licensing to
/// worry about.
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

    var style: SoundStyle = .simple {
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
        let tone = params.tone * Double.random(in: 0.94...1.06)

        // A very short linear fade-in avoids a digital "pop" at sample 0
        // (jumping straight from silence to full amplitude is itself a
        // burst of harsh broadband noise) -- part of why the old clicks
        // sounded harsh.
        let fadeInFrames = max(1, Int(sampleRate * 0.0008))

        var noiseState = 0.0
        for frame in 0..<Int(frameCount) {
            let t = Double(frame) / sampleRate

            // Tick: low-pass-filtered noise, so it reads as a soft "tick"
            // rather than a burst of full-spectrum static.
            let rawNoise = Double.random(in: -1...1)
            noiseState += params.noiseCutoff * (rawNoise - noiseState)
            let clickEnvelope = exp(-t * params.clickDecay)
            let clickComponent = noiseState * clickEnvelope * params.clickLevel

            // Body: a plain tone that decays a bit slower than the tick,
            // giving the click its pitch -- the "thock" of a mechanical
            // keyboard's keycap and plate.
            let bodyEnvelope = exp(-t * params.bodyDecay)
            let bodyComponent = sin(2 * Double.pi * tone * t) * bodyEnvelope * params.bodyLevel

            var sample = (clickComponent + bodyComponent) * params.gain
            if frame < fadeInFrames {
                sample *= Double(frame) / Double(fadeInFrames)
            }
            data[frame] = Float(max(-1, min(1, sample)))
        }

        return buffer
    }
}
