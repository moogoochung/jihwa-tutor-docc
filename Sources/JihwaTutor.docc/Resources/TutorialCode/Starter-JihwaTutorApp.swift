import SwiftUI

@main
struct JihwaTutorApp: App {

    @State private var model = TutorModel()

    var body: some Scene {
        WindowGroup(id: "tutor") {
            TabView {
                TutorView()
                    .tabItem { Label("연습", systemImage: "hand.raised") }
                LabView()
                    .tabItem { Label("단계별 확인", systemImage: "checklist") }
            }
            .environment(model)
        }
        .defaultSize(width: 720, height: 900)

        ImmersiveSpace(id: "practice") {
            PracticeSpace()
                .environment(model)
        }
        .immersionStyle(selection: .constant(.mixed), in: .mixed)
    }
}
