import ARKit
import SwiftUI

/// 1~2단계에서 만든 코드를 확인하는 화면.
/// 연습 화면과 따로 가짜 손을 재생하므로 몰입 공간을 열지 않아도 된다.
struct LabView: View {
    @State private var sample: HandSample?
    @State private var injectError = true
    @State private var bentIndex = false
    @State private var captures: [PoseFeature] = []
    @State private var deviations: [Float] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                handData
                features
                recorder
            }
            .monospacedDigit()
            .padding(32)
        }
        .task(id: injectError) {
            await play(injectedError: injectError ? 0.35 : 0)
        }
    }

    /// 가짜 손을 재생하고, 받은 프레임을 화면에 넘긴다.
    private func play(injectedError: Float) async {
        let feed = MockHandFeed()
        feed.injectedError = injectedError
        await feed.start()
        defer { feed.stop() }
        for await frame in feed.samples {
            sample = frame
        }
    }

    // MARK: - 가짜 손

    private var handData: some View {
        GroupBox("가짜 손 · 굽힘각 (라디안)") {
            VStack(alignment: .leading, spacing: 8) {
                Toggle("중지 가운데 관절 bend[7]에 오차 0.35 더하기", isOn: $injectError)
                if let sample {
                    let bend = sample.feature.bend
                    ForEach(FingerName.allCases, id: \.rawValue) { finger in
                        let start = finger.rawValue * 3
                        LabeledContent("\(finger.korean) · bend[\(start)…\(start + 2)]") {
                            Text(bend[start..<start + 3].map { format($0, digits: 2) }.joined(separator: "  "))
                        }
                    }
                    Text("손 크기 \(format(sample.handSpan, digits: 3))m · 손 \(sample.chirality == .right ? "오른쪽" : "왼쪽")")
                        .font(.caption)
                } else {
                    Label("가짜 손 데이터를 기다리는 중입니다.", systemImage: "hourglass")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - 1단계 · 22개 특징

    private var features: some View {
        let feature = PoseFeature(bend: PoseFeature.bendAngles(testJoint),
                                  spread: PoseFeature.spreadAngles(testJoint),
                                  palmNormal: PoseFeature.palmNormal(testJoint))
        return GroupBox("1단계 · 테스트 손을 22개 값으로") {
            VStack(alignment: .leading, spacing: 12) {
                Toggle("테스트 손의 검지 가운데 관절을 직각으로 굽히기", isOn: $bentIndex)
                values("굽힘 (도)", feature.bend.map { $0 * 180 / .pi })
                values("벌림 (도)", feature.spread.map { $0 * 180 / .pi })
                values("손바닥 법선", [feature.palmNormal.x, feature.palmNormal.y, feature.palmNormal.z], digits: 2)
                Text("합계 \(feature.bend.count + feature.spread.count + 3)차원 · 목표 \(PoseFeature.dimension)차원")
                    .font(.headline)
            }
            .padding(.vertical, 8)
        }
    }

    /// 손목을 원점에 둔 테스트용 오른손 관절 좌표(미터). 엄지를 뺀 네 손가락은 +y로 곧게 뻗는다.
    private func testJoint(_ name: HandSkeleton.JointName) -> SIMD3<Float> {
        let along: [Float] = [0.03, 0.09, 0.13, 0.16, 0.18]   // 뿌리 → 끝
        for (finger, chain) in PoseFeature.jointChains.enumerated() {
            guard name != .wrist, let i = chain.firstIndex(of: name) else { continue }
            if finger == 0 { return SIMD3<Float>(0.7, 0.7, 0) * along[i] }   // 엄지는 비스듬히
            let x = 0.04 - 0.02 * Float(finger)
            if finger == 1, bentIndex, i >= 3 {
                return SIMD3(x, along[2], along[i] - along[2])   // 검지 가운데 관절에서 직각으로 꺾는다
            }
            return SIMD3(x, along[i], 0)
        }
        return .zero   // 손목
    }

    // MARK: - 2단계 · 기준 포즈 기록

    private var recorder: some View {
        GroupBox("2단계 · ㄱ 기준 포즈 기록") {
            VStack(alignment: .leading, spacing: 12) {
                Text("맨 위 가짜 손의 오차 토글을 끈 뒤 기록하세요. 등록값은 앱을 끄면 사라집니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack {
                    Button("현재 포즈 기록 (\(captures.count)/5)") {
                        if let feature = sample?.feature { captures.append(feature) }
                    }
                    .disabled(sample == nil || captures.count >= 5)

                    Button("평균 등록") {
                        deviations = ReferenceLibrary.shared.register(.giyeok, samples: captures)?.stdDev ?? []
                    }
                    .disabled(captures.count != 5 || !deviations.isEmpty)

                    Button("다시 기록") {
                        captures.removeAll()
                        deviations.removeAll()
                    }
                }
                if deviations.count == PoseFeature.bendCount {
                    Text("관절별 표준편차 (도)").font(.subheadline.weight(.semibold))
                    ForEach(FingerName.allCases, id: \.rawValue) { finger in
                        let start = finger.rawValue * 3
                        LabeledContent(finger.korean) {
                            Text(deviations[start..<start + 3].map { format($0 * 180 / .pi, digits: 2) }.joined(separator: " · "))
                        }
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - 표시

    private func values(_ label: String, _ numbers: [Float], digits: Int = 0) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(label) \(numbers.count)개").font(.subheadline.weight(.semibold))
            Text(numbers.map { format($0, digits: digits) }.joined(separator: "  "))
        }
    }

    /// 반올림한 뒤 0을 더해 "-0"이 찍히지 않게 한다.
    private func format(_ value: Float, digits: Int) -> String {
        let scale = pow(10, Float(digits))
        return String(format: "%.\(digits)f", (value * scale).rounded() / scale + 0)
    }
}
