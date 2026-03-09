import Foundation
import Speech
import AVFoundation
import UserNotifications

/// Manages wake word detection and voice command processing.
/// Uses Apple Speech framework for continuous speech recognition.
@MainActor
class VoiceCommandManager: ObservableObject {

    // MARK: - Published State

    @Published var isListeningForWakeWord = false
    @Published var isListeningForCommand = false
    @Published var recognizedCommand = ""
    @Published var showError = false
    @Published var errorMessage = ""

    // MARK: - Services

    private let alarmService = AlarmService.shared
    private let timerService = CountdownTimerService.shared
    private let recordingService = RecordingService.shared

    // MARK: - Speech Recognition

    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "nb-NO"))
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var commandTimeoutTask: Task<Void, Never>?

    // MARK: - Permissions

    func requestPermissions() {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            Task { @MainActor in
                guard status == .authorized else {
                    self?.showError(message: "Talegjenkjenning er ikke tilgjengelig. Gi tilgang i Innstillinger.")
                    return
                }
            }
        }

        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard granted else {
                    self?.showError(message: "Mikrofontilgang er påkrevd. Gi tilgang i Innstillinger.")
                    return
                }
            }
        }

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    // MARK: - Wake Word Listening

    func startListeningForWakeWord() {
        guard speechRecognizer?.isAvailable == true else {
            showError(message: "Talegjenkjenning er ikke tilgjengelig.")
            return
        }
        stopRecognition()
        startRecognition(mode: .wakeWord)
        isListeningForWakeWord = true
    }

    func stopListeningForWakeWord() {
        stopRecognition()
        isListeningForWakeWord = false
    }

    // MARK: - Command Listening

    func cancelCommand() {
        commandTimeoutTask?.cancel()
        isListeningForCommand = false
        recognizedCommand = ""
        if isListeningForWakeWord {
            startRecognition(mode: .wakeWord)
        }
    }

    // MARK: - Recognition Engine

    private enum RecognitionMode {
        case wakeWord
        case command
    }

    private func startRecognition(mode: RecognitionMode) {
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            showError(message: "Kunne ikke konfigurere lyd: \(error.localizedDescription)")
            return
        }

        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest else { return }

        recognitionRequest.shouldReportPartialResults = true
        recognitionRequest.taskHint = mode == .wakeWord ? .dictation : .dictation

        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            Task { @MainActor in
                guard let self else { return }

                if let result {
                    let text = result.bestTranscription.formattedString.lowercased()

                    switch mode {
                    case .wakeWord:
                        if text.contains("hei claude") || text.contains("hey claude") || text.contains("hei klåd") {
                            self.onWakeWordDetected()
                        }
                    case .command:
                        self.recognizedCommand = result.bestTranscription.formattedString
                        if result.isFinal {
                            self.processCommand(text)
                        }
                    }
                }

                if error != nil {
                    if mode == .wakeWord && self.isListeningForWakeWord {
                        // Restart recognition for continuous listening
                        self.stopRecognition()
                        try? await Task.sleep(for: .milliseconds(500))
                        if self.isListeningForWakeWord {
                            self.startRecognition(mode: .wakeWord)
                        }
                    }
                }
            }
        }

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            recognitionRequest.append(buffer)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            showError(message: "Kunne ikke starte lydmotor: \(error.localizedDescription)")
        }
    }

    private func stopRecognition() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
    }

    // MARK: - Wake Word Handling

    private func onWakeWordDetected() {
        stopRecognition()
        isListeningForCommand = true
        recognizedCommand = ""

        // Play feedback sound
        AudioServicesPlaySystemSound(1113)

        // Start command recognition
        startRecognition(mode: .command)

        // Timeout after 10 seconds
        commandTimeoutTask = Task {
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled else { return }
            if self.isListeningForCommand {
                self.cancelCommand()
            }
        }
    }

    // MARK: - Command Processing

    private func processCommand(_ text: String) {
        commandTimeoutTask?.cancel()
        isListeningForCommand = false

        let command = text.lowercased()

        if let alarmTime = parseAlarmCommand(command) {
            alarmService.setAlarm(time: alarmTime)
            provideFeedback("Alarm satt til \(alarmTime.formatted)")
        } else if let duration = parseTimerCommand(command) {
            timerService.startCountdown(seconds: duration.totalSeconds, label: duration.label)
            provideFeedback("Nedtelling startet: \(duration.label)")
        } else if command.contains("start opptak") || command.contains("ta opp") || command.contains("spill inn") {
            recordingService.startRecording()
            provideFeedback("Opptak startet")
        } else if command.contains("stopp opptak") || command.contains("stopp innspilling") {
            recordingService.stopRecording()
            provideFeedback("Opptak stoppet")
        } else if command.contains("stopp alarm") || command.contains("skru av alarm") {
            alarmService.stopAlarm()
            provideFeedback("Alarm stoppet")
        } else if command.contains("stopp nedtelling") || command.contains("avbryt nedtelling") {
            timerService.stopCountdown()
            provideFeedback("Nedtelling stoppet")
        } else {
            provideFeedback("Beklager, jeg forsto ikke kommandoen")
        }

        // Resume wake word listening
        recognizedCommand = ""
        if isListeningForWakeWord || true {
            isListeningForWakeWord = true
            Task {
                try? await Task.sleep(for: .seconds(1))
                startRecognition(mode: .wakeWord)
            }
        }
    }

    // MARK: - Command Parsing

    private struct AlarmTime {
        let hour: Int
        let minute: Int
        var formatted: String {
            String(format: "%02d:%02d", hour, minute)
        }
    }

    private struct TimerDuration {
        let totalSeconds: Int
        let label: String
    }

    private func parseAlarmCommand(_ text: String) -> AlarmTime? {
        guard text.contains("alarm") || text.contains("vekk meg") || text.contains("vekkerklokke") else {
            return nil
        }

        // Match patterns like "07:30", "7 30", "07 30"
        let timePattern = /(\d{1,2})\s*[:\.]\s*(\d{2})/
        if let match = text.firstMatch(of: timePattern) {
            let hour = Int(match.1) ?? 0
            let minute = Int(match.2) ?? 0
            if hour >= 0 && hour < 24 && minute >= 0 && minute < 60 {
                return AlarmTime(hour: hour, minute: minute)
            }
        }

        // Match "klokka 7" or "klokken 14"
        let simplePattern = /(?:klokka|klokken|til)\s+(\d{1,2})/
        if let match = text.firstMatch(of: simplePattern) {
            let hour = Int(match.1) ?? 0
            if hour >= 0 && hour < 24 {
                return AlarmTime(hour: hour, minute: 0)
            }
        }

        return nil
    }

    private func parseTimerCommand(_ text: String) -> TimerDuration? {
        guard text.contains("nedtelling") || text.contains("timer") || text.contains("tidtaker")
                || text.contains("minutt") || text.contains("sekund") else {
            return nil
        }

        var totalSeconds = 0
        var parts: [String] = []

        // Match hours
        let hourPattern = /(\d+)\s*(?:time|timer)/
        if let match = text.firstMatch(of: hourPattern) {
            let hours = Int(match.1) ?? 0
            totalSeconds += hours * 3600
            parts.append("\(hours) time\(hours == 1 ? "" : "r")")
        }

        // Match minutes
        let minutePattern = /(\d+)\s*(?:minutt|minutter|min)/
        if let match = text.firstMatch(of: minutePattern) {
            let minutes = Int(match.1) ?? 0
            totalSeconds += minutes * 60
            parts.append("\(minutes) minutt\(minutes == 1 ? "" : "er")")
        }

        // Match seconds
        let secondPattern = /(\d+)\s*(?:sekund|sekunder|sek)/
        if let match = text.firstMatch(of: secondPattern) {
            let seconds = Int(match.1) ?? 0
            totalSeconds += seconds
            parts.append("\(seconds) sekund\(seconds == 1 ? "" : "er")")
        }

        guard totalSeconds > 0 else { return nil }
        return TimerDuration(totalSeconds: totalSeconds, label: parts.joined(separator: " "))
    }

    // MARK: - Feedback

    private func provideFeedback(_ message: String) {
        AudioServicesPlaySystemSound(1519) // Haptic tap
        recognizedCommand = message

        // Also speak the feedback
        let utterance = AVSpeechUtterance(string: message)
        utterance.voice = AVSpeechSynthesisVoice(language: "nb-NO")
        utterance.rate = 0.5
        let synthesizer = AVSpeechSynthesizer()
        synthesizer.speak(utterance)
    }

    private func showError(message: String) {
        errorMessage = message
        showError = true
    }
}
