import Foundation

/// 틀렸다는 사실이 아니라 무엇을 어떻게 바꿔야 하는지를 말한다.
/// 한 번에 하나. 여러 개를 한꺼번에 말하면 사용자는 아무것도 고치지 못한다.
struct Coach: Sendable {
    var bendTolerance: Float = 0.26
    var orientationTolerance: Float = 0.44

    func advice(for match: PoseMatch) -> String? {
        // TODO(3단계): 오차 비율이 가장 큰 관절 하나를 골라 고칠 방향을 문장으로 만드세요.
        nil
    }

    /// 약지와 새끼를 따로 접어야 하는 글자에서 한 번만 띄우는 안내.
    /// 두 손가락은 힘줄을 나눠 쓰기 때문에 완전히 분리되지 않는 사람이 많다.
    func note(for match: PoseMatch) -> String? {
        guard let base = match.bendTolerance.first,
              let ring = match.bendTolerance[safe: FingerName.ring.rawValue * 3],
              ring > base else { return nil }
        return "약지와 새끼는 힘줄을 나눠 써서 따로 접기 어렵습니다. 이 글자는 두 손가락을 넉넉하게 봅니다."
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
