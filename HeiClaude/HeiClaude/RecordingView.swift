import SwiftUI

struct RecordingView: View {
    @StateObject private var recordingService = RecordingService.shared

    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Spacer()

                // Recording indicator
                recordingIndicator

                // Record button
                recordButton

                Spacer()

                // Recordings list
                if !recordingService.recordings.isEmpty {
                    recordingsList
                }
            }
            .navigationTitle("Taleopptak")
        }
    }

    private var recordingIndicator: some View {
        VStack(spacing: 12) {
            if recordingService.isRecording {
                HStack(spacing: 8) {
                    Circle()
                        .fill(.red)
                        .frame(width: 12, height: 12)
                        .opacity(recordingService.isRecording ? 1 : 0)
                        .animation(
                            .easeInOut(duration: 0.6).repeatForever(autoreverses: true),
                            value: recordingService.isRecording
                        )
                    Text("Tar opp...")
                        .font(.headline)
                        .foregroundStyle(.red)
                }

                Text(recordingService.formattedDuration)
                    .font(.system(size: 48, weight: .light, design: .rounded))
                    .monospacedDigit()
            } else {
                Image(systemName: "mic.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(.purple.opacity(0.3))

                Text("Klar til opptak")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                Text("Si \"Hei Claude, start opptak\"\neller trykk knappen under")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var recordButton: some View {
        Button {
            if recordingService.isRecording {
                recordingService.stopRecording()
            } else {
                recordingService.startRecording()
            }
        } label: {
            ZStack {
                Circle()
                    .fill(recordingService.isRecording ? .red.opacity(0.15) : .purple.opacity(0.15))
                    .frame(width: 80, height: 80)

                if recordingService.isRecording {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(.red)
                        .frame(width: 28, height: 28)
                } else {
                    Circle()
                        .fill(.red)
                        .frame(width: 32, height: 32)
                }
            }
        }
    }

    private var recordingsList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Mine opptak")
                    .font(.headline)
                Spacer()
                Text("\(recordingService.recordings.count) opptak")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)

            List {
                ForEach(recordingService.recordings) { recording in
                    HStack {
                        Button {
                            recordingService.playRecording(recording)
                        } label: {
                            Image(systemName: "play.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.purple)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(recording.fileName)
                                .font(.caption)
                                .lineLimit(1)
                            Text(recording.formattedDate)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Text(recording.formattedDuration)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        recordingService.deleteRecording(recordingService.recordings[index])
                    }
                }
            }
            .listStyle(.plain)
            .frame(maxHeight: 250)
        }
    }
}

#Preview {
    RecordingView()
}
