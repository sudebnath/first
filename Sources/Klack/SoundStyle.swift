import Foundation

/// A sound "profile" -- like picking a different switch type on a mechanical
/// keyboard. Each click is synthesized as two layered parts, same as a real
/// switch: a short, bright "tick" transient (the switch actuating) and a
/// lower-pitched "body" tone (the keycap bottoming out) that decays a bit
/// slower. Mixing the two in different proportions is what makes "Simple"
/// sound like a soft, unobtrusive tap and "Mechanical" sound like an actual
/// mechanical keyboard.
enum SoundStyle: Int, CaseIterable {
    case simple
    case clicky
    case mechanical

    var displayName: String {
        switch self {
        case .simple: return "Simple"
        case .clicky: return "Clicky"
        case .mechanical: return "Mechanical Keyboard"
        }
    }

    struct Parameters {
        let duration: Double     // seconds, total length of the click
        let clickDecay: Double   // decay rate of the tick transient (higher = shorter/snappier)
        let bodyDecay: Double    // decay rate of the tonal body (higher = shorter)
        let clickLevel: Double   // 0...1, how much of the noisy tick transient is present
        let bodyLevel: Double    // 0...1, how much of the tonal body is present
        let tone: Double         // Hz, pitch of the tonal body
        let noiseCutoff: Double  // 0...1, low-pass filter amount applied to the tick's
                                  // noise so it reads as a soft "tick" rather than harsh static
                                  // (lower = duller/softer, higher = brighter/crisper)
        let gain: Double         // 0...1 overall relative loudness
    }

    private var base: Parameters {
        switch self {
        case .simple:
            // Mostly a soft, quiet tonal tap with just a touch of texture.
            // No harsh noise burst -- this is the "not irritating" default.
            return Parameters(duration: 0.035, clickDecay: 220, bodyDecay: 140, clickLevel: 0.12, bodyLevel: 0.5, tone: 1100, noiseCutoff: 0.30, gain: 0.45)
        case .clicky:
            // Crisper and brighter, with a more present (but still filtered,
            // not harsh) tick.
            return Parameters(duration: 0.05, clickDecay: 260, bodyDecay: 70, clickLevel: 0.4, bodyLevel: 0.5, tone: 2000, noiseCutoff: 0.5, gain: 0.6)
        case .mechanical:
            // A real mechanical keyboard: a short, filtered tick from the
            // switch, followed by a deeper, longer "thock" from the keycap
            // and plate.
            return Parameters(duration: 0.11, clickDecay: 200, bodyDecay: 26, clickLevel: 0.35, bodyLevel: 0.85, tone: 240, noiseCutoff: 0.22, gain: 0.75)
        }
    }

    /// Adjusts the base timbre per key category so, e.g., the space bar
    /// sounds bigger/lower and modifiers sound smaller/quieter.
    func parameters(for category: KeySoundCategory) -> Parameters {
        let b = base
        switch category {
        case .normal:
            return b
        case .space:
            return Parameters(duration: b.duration * 1.6, clickDecay: b.clickDecay, bodyDecay: b.bodyDecay * 0.6, clickLevel: b.clickLevel, bodyLevel: b.bodyLevel, tone: b.tone * 0.55, noiseCutoff: b.noiseCutoff, gain: b.gain * 1.1)
        case .enter:
            return Parameters(duration: b.duration * 1.3, clickDecay: b.clickDecay, bodyDecay: b.bodyDecay * 0.75, clickLevel: b.clickLevel, bodyLevel: b.bodyLevel, tone: b.tone * 0.7, noiseCutoff: b.noiseCutoff, gain: b.gain)
        case .backspace:
            return Parameters(duration: b.duration * 1.1, clickDecay: b.clickDecay, bodyDecay: b.bodyDecay * 0.85, clickLevel: min(b.clickLevel + 0.1, 1.0), bodyLevel: b.bodyLevel, tone: b.tone * 1.25, noiseCutoff: b.noiseCutoff, gain: b.gain * 0.95)
        case .modifier:
            return Parameters(duration: b.duration * 0.7, clickDecay: b.clickDecay * 1.2, bodyDecay: b.bodyDecay * 1.3, clickLevel: b.clickLevel * 0.8, bodyLevel: b.bodyLevel * 0.8, tone: b.tone * 0.85, noiseCutoff: b.noiseCutoff, gain: b.gain * 0.6)
        }
    }
}
