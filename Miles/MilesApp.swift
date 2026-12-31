import SwiftUI

@main
struct MilesApp: App {
    @Environment(\.scenePhase) private var scenePhase
    private let options: LaunchOptions
    @State private var model: RunsModel

    init() {
        let options = LaunchOptions()
        self.options = options
        _model = State(initialValue: RunsModel(options: options))
    }

    var body: some Scene {
        WindowGroup {
            ContentView(model: model, span: options.span)
                .preferredColorScheme(options.colorScheme)
        }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active {
                Task { await model.refresh() }
            }
        }
    }
}
