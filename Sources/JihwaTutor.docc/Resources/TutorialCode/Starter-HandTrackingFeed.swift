import ARKit
import simd
import OSLog
import QuartzCore

/// 실기기 경로. 손 스켈레톤 추적은 몰입 공간에서만 동작한다.
///
/// 관절 좌표와 카메라 프레임은 기기 밖으로 내보내지 않는다.
/// 파일 · 로그 · 네트워크 · 분석 도구 어디에도 남기지 않는다.
@MainActor
final class HandTrackingFeed: HandFeed {
    private let session = ARKitSession()
    private let provider = HandTrackingProvider()
    private let logger = Logger(subsystem: "JihwaTutor", category: "HandTracking")

    private var continuation: AsyncStream<HandSample>.Continuation?
    private var task: Task<Void, Never>?

    /// 주로 쓰는 손. 설정에서 고를 수 있다.
    var preferredChirality: HandAnchor.Chirality = .right

    let samples: AsyncStream<HandSample>

    init() {
        var cont: AsyncStream<HandSample>.Continuation!
        samples = AsyncStream { cont = $0 }
        continuation = cont
    }

    static var isSupported: Bool { HandTrackingProvider.isSupported }

    func start() async {
        // TODO(5단계): ARKitSession에 손 추적 제공자를 등록하고, 앵커 업데이트를 handle(_:)로 넘기세요.
    }

    func stop() {
        task?.cancel()
        task = nil
        session.stop()
        continuation?.finish()
    }

    private func handle(_ anchor: HandAnchor) {
        // TODO(5단계): 고른 손의 스켈레톤에서 특징을 뽑아 샘플로 보내세요.
    }
}
