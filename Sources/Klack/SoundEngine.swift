import Cocoa

/// Synthesizes and plays short percussive "click" sounds in response to key
/// presses. Each click is built from two layered, independently-decaying
/// parts -- a short low-pass-filtered noise "tick" (the switch actuating)
/// and a tonal "body" (the keycap/plate) -- rather than shipping recorded
/// samples, so the app has no external audio assets and no licensing to
/// worry about.
///
/// Playback goes through `NSSound` rather than `AVAudioEngine`: it's a much
/// smaller surface area (no audio graph, no device/format negotiation to get
/// wrong) and is the same mechanism macOS itself uses for system sound
/// effects, so it's the more robust choice for "just play this short sound."
final class SoundEngine {
    /// A small round-robin pool of pre-rendered `NSSound` instances per
    /// category, so fast/overlapping keystrokes don't cut each other off
    /// and repeated keys don't sound identical every time.
    private var pools: [KeySoundCategory: [NSSound]] = [:]
    private var nextIndex: [KeySoundCategory: Int] = [:]

    private let voicesPerCategory = 4
    private let sampleRate = 44_100.0

    var volume: Float = 0.6 {
        didSet {
            for sounds in pools.values {
                sounds.forEach { $0.volume = volume }
            }
        }
    }

    var style: SoundStyle = .simple {
        didSet { regenerate() }
    }

    init() {
        regenerate()
    }

    func play(_ category: KeySoundCategory) {
        guard let sounds = pools[category], !sounds.isEmpty else { return }
        let index = nextIndex[category, default: 0]
        nextIndex[category] = (index + 1) % sounds.count

        let sound = sounds[index]
        sound.stop()
        if !sound.play() {
            NSLog("Klack: NSSound failed to play a \(category) click")
        }
    }

    private func regenerate() {
        var newPools: [KeySoundCategory: [NSSound]] = [:]
        for category in KeySoundCategory.allCases {
            var sounds: [NSSound] = []
            for _ in 0..<voicesPerCategory {
                let wav = makeWAVData(for: category)
                guard let sound = NSSound(data: wav) else {
                    NSLog("Klack: failed to create NSSound for \(category)")
                    continue
                }
                sound.volume = volume
                sounds.append(sound)
            }
            newPools[category] = sounds
        }
        pools = newPools
        nextIndex = [:]
    }

    private func makeWAVData(for category: KeySoundCategory) -> Data {
        let params = style.parameters(for: category)
        let frameCount = Int(sampleRate * params.duration)
        // Small per-variant randomization so identical categories still vary.
        let tone = params.tone * Double.random(in: 0.94...1.06)

        // A very short linear fade-in avoids a digital "pop" at sample 0
        // (jumping straight from silence to full amplitude is itself a
        // burst of harsh broadband noise).
        let fadeInFrames = max(1, Int(sampleRate * 0.0008))

        var samples = [Int16](repeating: 0, count: frameCount)
        var noiseState = 0.0

        for frame in 0..<frameCount {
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
            sample = max(-1, min(1, sample))
            samples[frame] = Int16((sample * Double(Int16.max)).rounded())
        }

        return wavData(from: samples)
    }

    /// Wraps 16-bit mono PCM samples in a minimal RIFF/WAVE header. Both
    /// Apple Silicon and Intel Macs are little-endian, matching WAV's
    /// required byte order, so the raw sample bytes can be appended as-is.
    private func wavData(from samples: [Int16]) -> Data {
        let bitsPerSample: UInt16 = 16
        let channels: UInt16 = 1
        let byteRate = UInt32(sampleRate) * UInt32(channels) * UInt32(bitsPerSample / 8)
        let blockAlign = channels * (bitsPerSample / 8)
        let dataSize = UInt32(samples.count * MemoryLayout<Int16>.size)

        var data = Data()

        func appendASCII(_ string: String) {
            data.append(contentsOf: string.utf8)
        }
        func appendUInt32LE(_ value: UInt32) {
            data.append(contentsOf: withUnsafeBytes(of: value.littleEndian, Array.init))
        }
        func appendUInt16LE(_ value: UInt16) {
            data.append(contentsOf: withUnsafeBytes(of: value.littleEndian, Array.init))
        }

        appendASCII("RIFF")
        appendUInt32LE(36 + dataSize)
        appendASCII("WAVE")

        appendASCII("fmt ")
        appendUInt32LE(16) // PCM fmt chunk size
        appendUInt16LE(1)  // audio format: PCM
        appendUInt16LE(channels)
        appendUInt32LE(UInt32(sampleRate))
        appendUInt32LE(byteRate)
        appendUInt16LE(blockAlign)
        appendUInt16LE(bitsPerSample)

        appendASCII("data")
        appendUInt32LE(dataSize)
        samples.withUnsafeBufferPointer { buffer in
            data.append(buffer)
        }

        return data
    }
}
