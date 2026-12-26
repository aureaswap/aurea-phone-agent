import Foundation

/// AUREA micro moments catalogue (original, 2026-12-26).
/// 18 named, finite motions shared by iPhone/Android/Web.
/// No decorative infinite loops: state motions run a few
/// cycles and rest. Reduce Motion drops transforms.
public enum AureaMicro: String, CaseIterable {
    case press, send, stampPop, reactionPop, msgRise
    case listening, recording, thinking, speaking
    case approve, reject, success, failure
    case panelIn, choice, spinOnce, copy, inputFocus

    public var duration: Double {
        switch self {
        case .press, .choice: return 0.22
        case .send, .approve: return 0.38
        case .stampPop, .reactionPop, .msgRise, .panelIn: return 0.3
        case .listening, .recording: return 0.85
        case .thinking: return 1.1
        case .speaking: return 0.5
        case .reject, .failure: return 0.45
        case .success, .copy: return 0.7
        case .spinOnce: return 0.55
        case .inputFocus: return 0.3
        }
    }
    public var cycles: Int {
        switch self {
        case .listening: return 3
        case .recording, .thinking: return 4
        case .speaking: return 6
        default: return 1
        }
    }
}
