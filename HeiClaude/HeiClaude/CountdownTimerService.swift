import Foundation
import UserNotifications
import AVFoundation

/// Manages countdown timers with background notification support.
@MainActor
class CountdownTimerService: ObservableObject {
    static let shared = CountdownTimerService()

    @Published var isRunning = false
    @Published var remainingSeconds: Int = 0
    @Published var totalSeconds: Int = 0
    @Published var label: String = ""
    @Published var timerHistory: [TimerRecord] = []

    private var timer: Timer?

    private init() {}

    // MARK: - Timer Operations

    func startCountdown(seconds: Int, label: String = "Nedtelling") {
        stopCountdown()

        self.totalSeconds = seconds
        self.remainingSeconds = seconds
        self.label = label
        self.isRunning = true

        scheduleCompletionNotification(seconds: seconds, label: label)

        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.remainingSeconds > 0 {
                    self.remainingSeconds -= 1
                } else {
                    self.timerCompleted()
                }
            }
        }
    }

    func stopCountdown() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        cancelCompletionNotification()
    }

    func pauseCountdown() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        cancelCompletionNotification()
    }

    func resumeCountdown() {
        guard remainingSeconds > 0 else { return }
        isRunning = true

        scheduleCompletionNotification(seconds: remainingSeconds, label: label)

        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.remainingSeconds > 0 {
                    self.remainingSeconds -= 1
                } else {
                    self.timerCompleted()
                }
            }
        }
    }

    // MARK: - Formatting

    var formattedTime: String {
        let hours = remainingSeconds / 3600
        let minutes = (remainingSeconds % 3600) / 60
        let seconds = remainingSeconds % 60

        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return Double(totalSeconds - remainingSeconds) / Double(totalSeconds)
    }

    // MARK: - Private

    private func timerCompleted() {
        timer?.invalidate()
        timer = nil
        isRunning = false

        let record = TimerRecord(label: label, duration: totalSeconds, completedAt: Date())
        timerHistory.insert(record, at: 0)

        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        AudioServicesPlaySystemSound(1005)

        remainingSeconds = 0
    }

    private func scheduleCompletionNotification(seconds: Int, label: String) {
        let content = UNMutableNotificationContent()
        content.title = "Nedtelling ferdig!"
        content.body = label
        content.sound = .defaultCritical

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        let request = UNNotificationRequest(identifier: "countdown_timer", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func cancelCompletionNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["countdown_timer"]
        )
    }
}

// MARK: - Timer Record

struct TimerRecord: Identifiable {
    let id = UUID()
    let label: String
    let duration: Int
    let completedAt: Date

    var formattedDuration: String {
        let minutes = duration / 60
        let seconds = duration % 60
        if minutes > 0 {
            return "\(minutes) min \(seconds) sek"
        }
        return "\(seconds) sek"
    }
}
