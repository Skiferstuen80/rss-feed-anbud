import Foundation
import AVFoundation

/// Manages audio recording with file persistence.
@MainActor
class RecordingService: ObservableObject {
    static let shared = RecordingService()

    @Published var isRecording = false
    @Published var recordingDuration: TimeInterval = 0
    @Published var recordings: [Recording] = []

    private var audioRecorder: AVAudioRecorder?
    private var timer: Timer?

    private init() {
        loadRecordings()
    }

    // MARK: - Recording Operations

    func startRecording() {
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try audioSession.setActive(true)
        } catch {
            return
        }

        let fileName = "opptak_\(Date().formatted(.iso8601)).m4a"
            .replacingOccurrences(of: ":", with: "-")
        let url = getDocumentsDirectory().appendingPathComponent(fileName)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            audioRecorder = try AVAudioRecorder(url: url, settings: settings)
            audioRecorder?.record()
            isRecording = true
            recordingDuration = 0

            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    self?.recordingDuration += 0.1
                }
            }
        } catch {
            // Recording failed to start
        }
    }

    func stopRecording() {
        guard isRecording else { return }

        audioRecorder?.stop()
        timer?.invalidate()
        timer = nil

        if let url = audioRecorder?.url {
            let recording = Recording(
                url: url,
                date: Date(),
                duration: recordingDuration
            )
            recordings.insert(recording, at: 0)
            saveRecordingMetadata()
        }

        isRecording = false
        audioRecorder = nil
    }

    func deleteRecording(_ recording: Recording) {
        try? FileManager.default.removeItem(at: recording.url)
        recordings.removeAll { $0.id == recording.id }
        saveRecordingMetadata()
    }

    func playRecording(_ recording: Recording) {
        let player = try? AVAudioPlayer(contentsOf: recording.url)
        player?.play()
    }

    // MARK: - Formatting

    var formattedDuration: String {
        let minutes = Int(recordingDuration) / 60
        let seconds = Int(recordingDuration) % 60
        let tenths = Int((recordingDuration.truncatingRemainder(dividingBy: 1)) * 10)
        return String(format: "%02d:%02d.%d", minutes, seconds, tenths)
    }

    // MARK: - File Management

    private func getDocumentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private func loadRecordings() {
        let documentsURL = getDocumentsDirectory()
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: documentsURL,
            includingPropertiesForKeys: [.creationDateKey, .contentModificationDateKey],
            options: .skipsHiddenFiles
        ) else { return }

        recordings = files
            .filter { $0.pathExtension == "m4a" }
            .compactMap { url in
                let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
                let date = attributes?[.creationDate] as? Date ?? Date()
                let asset = AVURLAsset(url: url)
                let duration = CMTimeGetSeconds(asset.duration)
                return Recording(url: url, date: date, duration: duration)
            }
            .sorted { $0.date > $1.date }
    }

    private func saveRecordingMetadata() {
        // Metadata is derived from filesystem, no explicit save needed
    }
}

// MARK: - Recording Model

struct Recording: Identifiable {
    let id = UUID()
    let url: URL
    let date: Date
    let duration: TimeInterval

    var fileName: String {
        url.deletingPathExtension().lastPathComponent
    }

    var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    var formattedDate: String {
        date.formatted(date: .abbreviated, time: .shortened)
    }
}
