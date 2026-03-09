import Foundation
import UserNotifications
import AVFoundation

/// Manages alarm scheduling, storage, and playback.
@MainActor
class AlarmService: ObservableObject {
    static let shared = AlarmService()

    @Published var alarms: [AlarmItem] = []
    @Published var activeAlarmID: UUID?

    private var audioPlayer: AVAudioPlayer?

    private init() {
        loadAlarms()
    }

    // MARK: - Alarm Operations

    func setAlarm(time: (hour: Int, minute: Int)) {
        let alarm = AlarmItem(
            hour: time.hour,
            minute: time.minute,
            isEnabled: true,
            label: "Alarm \(String(format: "%02d:%02d", time.hour, time.minute))"
        )
        alarms.append(alarm)
        scheduleNotification(for: alarm)
        saveAlarms()
    }

    func setAlarm(hour: Int, minute: Int, label: String = "") {
        let alarm = AlarmItem(
            hour: hour,
            minute: minute,
            isEnabled: true,
            label: label.isEmpty ? "Alarm \(String(format: "%02d:%02d", hour, minute))" : label
        )
        alarms.append(alarm)
        scheduleNotification(for: alarm)
        saveAlarms()
    }

    func toggleAlarm(_ alarm: AlarmItem) {
        guard let index = alarms.firstIndex(where: { $0.id == alarm.id }) else { return }
        alarms[index].isEnabled.toggle()
        if alarms[index].isEnabled {
            scheduleNotification(for: alarms[index])
        } else {
            cancelNotification(for: alarms[index])
        }
        saveAlarms()
    }

    func deleteAlarm(_ alarm: AlarmItem) {
        cancelNotification(for: alarm)
        alarms.removeAll { $0.id == alarm.id }
        saveAlarms()
    }

    func stopAlarm() {
        audioPlayer?.stop()
        activeAlarmID = nil
    }

    // MARK: - Notification Scheduling

    private func scheduleNotification(for alarm: AlarmItem) {
        let content = UNMutableNotificationContent()
        content.title = "Hei Claude - Alarm"
        content.body = alarm.label
        content.sound = .defaultCritical
        content.categoryIdentifier = "ALARM"

        var dateComponents = DateComponents()
        dateComponents.hour = alarm.hour
        dateComponents.minute = alarm.minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(identifier: alarm.id.uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }

    private func cancelNotification(for alarm: AlarmItem) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [alarm.id.uuidString]
        )
    }

    // MARK: - Persistence

    private func saveAlarms() {
        if let data = try? JSONEncoder().encode(alarms) {
            UserDefaults.standard.set(data, forKey: "saved_alarms")
        }
    }

    private func loadAlarms() {
        guard let data = UserDefaults.standard.data(forKey: "saved_alarms"),
              let saved = try? JSONDecoder().decode([AlarmItem].self, from: data) else { return }
        alarms = saved
    }
}

// MARK: - Alarm Model

struct AlarmItem: Identifiable, Codable {
    let id: UUID
    var hour: Int
    var minute: Int
    var isEnabled: Bool
    var label: String

    init(hour: Int, minute: Int, isEnabled: Bool, label: String) {
        self.id = UUID()
        self.hour = hour
        self.minute = minute
        self.isEnabled = isEnabled
        self.label = label
    }

    var timeString: String {
        String(format: "%02d:%02d", hour, minute)
    }

    var nextFireDate: Date? {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let calendar = Calendar.current
        let now = Date()
        guard var date = calendar.nextDate(after: now, matching: components, matchingPolicy: .nextTime) else {
            return nil
        }
        if date < now {
            date = calendar.date(byAdding: .day, value: 1, to: date) ?? date
        }
        return date
    }
}
