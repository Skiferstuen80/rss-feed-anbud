import SwiftUI

@main
struct HeiClaudeApp: App {
    @StateObject private var voiceManager = VoiceCommandManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(voiceManager)
        }
    }
}
