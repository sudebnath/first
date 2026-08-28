import Foundation

/// A rough sound "profile" -- like picking a different switch type on a
/// mechanical keyboard (linear, clicky, tactile-and-deep).
enum SoundStyle: Int, CaseIterable {
    case soft
    case clicky
    case thocky

    var displayName: String {
        switch self {
        case .soft: return "Soft"
        case .clicky: return "Clicky"
        case .thocky: return "Thocky (Deep)"
        }
    }

    struct Parameters {
        let duration: Double   // seconds
        let decay: Double      // envelope decay rate, higher = snappier
        let tone: Double       // Hz, center of the tonal component
        let noiseMix: Double   // 0 = pure tone, 1 = pure noise
        let gain: Double       // 0...1 relative loudness
    }

    private var base: Parameters {
        switch self {
        case .soft:
            return Parameters(duration: 0.05, decay: 60, tone: 900, noiseMix: 0.40, gain: 0.5)
        case .clicky:
            return Parameters(duration: 0.045, decay: 90, tone: 1800, noiseMix: 0.65, gain: 0.7)
        case .thocky:
            return Parameters(duration: 0.09, decay: 35, tone: 320, noiseMix: 0.50, gain: 0.8)
        }
    }

    /// Adjusts the base timbre per key category so, e.g., space bar sounds
    /// bigger/lower and modifiers sound smaller/quieter.
    func parameters(for category: KeySoundCategory) -> Parameters {
        let b = base
        switch category {
        case .normal:
            return b
        case .space:
            return Parameters(duration: b.duration * 1.6, decay: b.decay * 0.6, tone: b.tone * 0.5, noiseMix: b.noiseMix, gain: b.gain * 1.1)
        case .enter:
            return Parameters(duration: b.duration * 1.3, decay: b.decay * 0.75, tone: b.tone * 0.7, noiseMix: b.noiseMix, gain: b.gain)
        case .backspace:
            return Parameters(duration: b.duration * 1.1, decay: b.decay * 0.85, tone: b.tone * 1.3, noiseMix: min(b.noiseMix + 0.15, 1.0), gain: b.gain * 0.95)
        case .modifier:
            return Parameters(duration: b.duration * 0.7, decay: b.decay * 1.3, tone: b.tone * 0.8, noiseMix: b.noiseMix * 0.8, gain: b.gain * 0.6)
        }
    }
}
