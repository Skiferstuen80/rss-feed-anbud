import SwiftUI

struct TimerView: View {
    @StateObject private var timerService = CountdownTimerService.shared
    @State private var inputMinutes = 5
    @State private var inputSeconds = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                if timerService.isRunning || timerService.remainingSeconds > 0 {
                    activeTimerView
                } else {
                    timerPickerView
                }

                // Quick presets
                quickPresets

                // History
                if !timerService.timerHistory.isEmpty {
                    historySection
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Nedtelling")
        }
    }

    private var activeTimerView: some View {
        VStack(spacing: 20) {
            // Circular progress
            ZStack {
                Circle()
                    .stroke(Color.purple.opacity(0.2), lineWidth: 8)
                    .frame(width: 220, height: 220)

                Circle()
                    .trim(from: 0, to: 1 - timerService.progress)
                    .stroke(Color.purple, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 220, height: 220)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: timerService.progress)

                VStack(spacing: 4) {
                    Text(timerService.formattedTime)
                        .font(.system(size: 48, weight: .light, design: .rounded))
                        .monospacedDigit()
                    Text(timerService.label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // Controls
            HStack(spacing: 40) {
                Button {
                    timerService.stopCountdown()
                } label: {
                    Image(systemName: "stop.fill")
                        .font(.title2)
                        .frame(width: 60, height: 60)
                        .background(Circle().fill(.red.opacity(0.15)))
                        .foregroundStyle(.red)
                }

                Button {
                    if timerService.isRunning {
                        timerService.pauseCountdown()
                    } else {
                        timerService.resumeCountdown()
                    }
                } label: {
                    Image(systemName: timerService.isRunning ? "pause.fill" : "play.fill")
                        .font(.title2)
                        .frame(width: 60, height: 60)
                        .background(Circle().fill(.purple.opacity(0.15)))
                        .foregroundStyle(.purple)
                }
            }
        }
    }

    private var timerPickerView: some View {
        VStack(spacing: 16) {
            Text("Velg tid")
                .font(.headline)
                .foregroundStyle(.secondary)

            HStack(spacing: 0) {
                Picker("Minutter", selection: $inputMinutes) {
                    ForEach(0..<60, id: \.self) { min in
                        Text("\(min) min").tag(min)
                    }
                }
                .pickerStyle(.wheel)
                .frame(width: 130)

                Picker("Sekunder", selection: $inputSeconds) {
                    ForEach(0..<60, id: \.self) { sec in
                        Text("\(sec) sek").tag(sec)
                    }
                }
                .pickerStyle(.wheel)
                .frame(width: 130)
            }

            Button {
                let totalSeconds = inputMinutes * 60 + inputSeconds
                guard totalSeconds > 0 else { return }
                timerService.startCountdown(seconds: totalSeconds, label: "Nedtelling")
            } label: {
                Text("Start")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(RoundedRectangle(cornerRadius: 14).fill(.purple))
            }
            .padding(.horizontal, 40)
        }
    }

    private var quickPresets: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Hurtigvalg")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                presetButton("1 min", seconds: 60)
                presetButton("3 min", seconds: 180)
                presetButton("5 min", seconds: 300)
                presetButton("10 min", seconds: 600)
            }
        }
    }

    private func presetButton(_ title: String, seconds: Int) -> some View {
        Button {
            timerService.startCountdown(seconds: seconds, label: title)
        } label: {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.purple.opacity(0.1))
                )
                .foregroundStyle(.purple)
        }
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Historikk")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(timerService.timerHistory.prefix(5)) { record in
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.caption)
                    Text(record.label)
                        .font(.caption)
                    Spacer()
                    Text(record.formattedDuration)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

#Preview {
    TimerView()
}
