import SwiftUI

struct ContentView: View {
    @EnvironmentObject var voiceManager: VoiceCommandManager
    @State private var selectedTab = 0

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView

                // Status banner
                statusBanner

                // Main content
                TabView(selection: $selectedTab) {
                    AlarmView()
                        .tabItem {
                            Label("Alarm", systemImage: "alarm.fill")
                        }
                        .tag(0)

                    TimerView()
                        .tabItem {
                            Label("Nedtelling", systemImage: "timer")
                        }
                        .tag(1)

                    RecordingView()
                        .tabItem {
                            Label("Opptak", systemImage: "mic.fill")
                        }
                        .tag(2)
                }
                .tint(.purple)
            }

            // Listening overlay
            if voiceManager.isListeningForCommand {
                listeningOverlay
            }
        }
        .onAppear {
            voiceManager.requestPermissions()
        }
        .alert("Feil", isPresented: $voiceManager.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(voiceManager.errorMessage)
        }
    }

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Hei Claude")
                    .font(.title.bold())
                Text("Stemmeassistent")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Wake word toggle
            Button {
                if voiceManager.isListeningForWakeWord {
                    voiceManager.stopListeningForWakeWord()
                } else {
                    voiceManager.startListeningForWakeWord()
                }
            } label: {
                Image(systemName: voiceManager.isListeningForWakeWord ? "ear.fill" : "ear")
                    .font(.title2)
                    .foregroundStyle(voiceManager.isListeningForWakeWord ? .purple : .gray)
                    .symbolEffect(.pulse, isActive: voiceManager.isListeningForWakeWord)
            }
        }
        .padding()
    }

    private var statusBanner: some View {
        HStack {
            Circle()
                .fill(voiceManager.isListeningForWakeWord ? .green : .red)
                .frame(width: 8, height: 8)
            Text(voiceManager.isListeningForWakeWord
                 ? "Lytter etter \"Hei Claude\"..."
                 : "Stemmeaktivering av")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private var listeningOverlay: some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                PulsingMicView()

                Text("Jeg lytter...")
                    .font(.title2.bold())
                    .foregroundStyle(.white)

                Text(voiceManager.recognizedCommand.isEmpty
                     ? "Si en kommando"
                     : voiceManager.recognizedCommand)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                VStack(alignment: .leading, spacing: 8) {
                    commandHint("\"Sett alarm til 07:30\"")
                    commandHint("\"Start nedtelling 5 minutter\"")
                    commandHint("\"Start opptak\"")
                }
                .padding(.top, 10)

                Button("Avbryt") {
                    voiceManager.cancelCommand()
                }
                .foregroundStyle(.white.opacity(0.7))
                .padding(.top, 10)
            }
        }
        .transition(.opacity)
        .animation(.easeInOut, value: voiceManager.isListeningForCommand)
    }

    private func commandHint(_ text: String) -> some View {
        HStack {
            Image(systemName: "mic.fill")
                .font(.caption)
            Text(text)
                .font(.caption)
                .italic()
        }
        .foregroundStyle(.white.opacity(0.5))
    }
}

// MARK: - Pulsing Mic Animation

struct PulsingMicView: View {
    @State private var isPulsing = false

    var body: some View {
        ZStack {
            ForEach(0..<3) { i in
                Circle()
                    .stroke(Color.purple.opacity(0.3), lineWidth: 2)
                    .frame(width: 100 + CGFloat(i) * 30,
                           height: 100 + CGFloat(i) * 30)
                    .scaleEffect(isPulsing ? 1.2 : 0.9)
                    .opacity(isPulsing ? 0.0 : 0.6)
                    .animation(
                        .easeInOut(duration: 1.5)
                        .repeatForever(autoreverses: false)
                        .delay(Double(i) * 0.3),
                        value: isPulsing
                    )
            }

            Image(systemName: "mic.fill")
                .font(.system(size: 40))
                .foregroundStyle(.purple)
                .frame(width: 80, height: 80)
                .background(Circle().fill(.white))
        }
        .onAppear { isPulsing = true }
    }
}

#Preview {
    ContentView()
        .environmentObject(VoiceCommandManager())
}
