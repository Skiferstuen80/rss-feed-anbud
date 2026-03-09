import SwiftUI

struct AlarmView: View {
    @StateObject private var alarmService = AlarmService.shared
    @State private var showAddAlarm = false
    @State private var selectedHour = 7
    @State private var selectedMinute = 0

    var body: some View {
        NavigationStack {
            Group {
                if alarmService.alarms.isEmpty {
                    emptyState
                } else {
                    alarmList
                }
            }
            .navigationTitle("Alarmer")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddAlarm = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddAlarm) {
                addAlarmSheet
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "alarm.fill")
                .font(.system(size: 60))
                .foregroundStyle(.purple.opacity(0.4))
            Text("Ingen alarmer")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("Si \"Hei Claude, sett alarm til 07:30\"\neller trykk + for å legge til")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
    }

    private var alarmList: some View {
        List {
            ForEach(alarmService.alarms) { alarm in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(alarm.timeString)
                            .font(.system(size: 44, weight: .light, design: .rounded))
                            .foregroundStyle(alarm.isEnabled ? .primary : .secondary)
                        Text(alarm.label)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Toggle("", isOn: Binding(
                        get: { alarm.isEnabled },
                        set: { _ in alarmService.toggleAlarm(alarm) }
                    ))
                    .tint(.purple)
                }
                .padding(.vertical, 4)
            }
            .onDelete { indexSet in
                for index in indexSet {
                    alarmService.deleteAlarm(alarmService.alarms[index])
                }
            }
        }
    }

    private var addAlarmSheet: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Text("Ny alarm")
                    .font(.headline)

                HStack(spacing: 0) {
                    Picker("Timer", selection: $selectedHour) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(String(format: "%02d", hour)).tag(hour)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(width: 100)

                    Text(":")
                        .font(.title)
                        .fontWeight(.bold)

                    Picker("Minutter", selection: $selectedMinute) {
                        ForEach(0..<60, id: \.self) { minute in
                            Text(String(format: "%02d", minute)).tag(minute)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(width: 100)
                }

                Spacer()
            }
            .padding(.top, 30)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Avbryt") {
                        showAddAlarm = false
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lagre") {
                        alarmService.setAlarm(hour: selectedHour, minute: selectedMinute)
                        showAddAlarm = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    AlarmView()
}
