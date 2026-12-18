import ActivityKit
import AlarmKit
import AppIntents
import SwiftUI

struct DoomMetadata: AlarmMetadata {}

/// "Neem op" op het alarmscherm: opent de app met de opdracht.
struct AnswerIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Neem op"
    static var openAppWhenRun = true
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(true, forKey: "answered")
        return .result()
    }
}

@MainActor
final class DoomPhone: ObservableObject {
    @Published private(set) var calls: [Date]
    @Published private(set) var busy = false
    @Published var message: String?

    private let manager = AlarmManager.shared

    init() {
        calls = (UserDefaults.standard.array(forKey: "calls") as? [Date]) ?? []
    }

    func isActive(at now: Date) -> Bool { calls.contains { $0 > now } }
    func rung(at now: Date) -> Int { calls.filter { $0 <= now }.count }

    func activate(startMinute: Int, endMinute: Int, count: Int, gapMinutes: Int) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        guard await authorized() else { return }
        do {
            guard let window = Planner.window(startMinute: startMinute, endMinute: endMinute, now: .now)
            else { throw Planner.Failure.doesNotFit }
            let times = try Planner.times(in: window, count: count, gap: Double(gapMinutes) * 60)
            cancelAlarms()
            for time in times { try await ring(at: time) }
            save(times)
        } catch Planner.Failure.doesNotFit {
            message = "Zoveel oproepen passen niet meer in deze periode. Kies er minder, een langere periode of minder tijd ertussen."
        } catch {
            cancelAlarms()
            save([])
            message = "De alarmen konden niet gezet worden: \(error.localizedDescription)"
        }
    }

    func deactivate() {
        cancelAlarms()
        save([])
    }

    func test() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        guard await authorized() else { return }
        do {
            try await ring(at: .now.addingTimeInterval(15))
            message = "Vergrendel nu je iPhone. Hij belt over 15 seconden."
        } catch {
            message = "De test lukte niet: \(error.localizedDescription)"
        }
    }

    private func authorized() async -> Bool {
        let state = try? await manager.requestAuthorization()
        if state == .authorized { return true }
        message = "Dial of Doom mag geen alarmen zetten. Sta dit toe bij Instellingen > Apps > Dial of Doom."
        return false
    }

    private func ring(at date: Date) async throws {
        let alert = AlarmPresentation.Alert(
            title: "DIAL OF DOOM",
            stopButton: AlarmButton(text: "Leg af", textColor: .white, systemImageName: "phone.down.fill"),
            secondaryButton: AlarmButton(text: "Neem op", textColor: .white, systemImageName: "phone.fill"),
            secondaryButtonBehavior: .custom)
        let attributes = AlarmAttributes<DoomMetadata>(
            presentation: AlarmPresentation(alert: alert), metadata: DoomMetadata(), tintColor: .red)
        _ = try await manager.schedule(
            id: UUID(),
            configuration: AlarmManager.AlarmConfiguration<DoomMetadata>.alarm(
                schedule: .fixed(date), attributes: attributes, stopIntent: nil,
                secondaryIntent: AnswerIntent(), sound: .named("ring.wav")))
    }

    /// Vraagt iOS zelf welke alarmen er staan, zodat er nooit een achterblijft.
    private func cancelAlarms() {
        for alarm in (try? manager.alarms) ?? [] { try? manager.cancel(id: alarm.id) }
    }

    private func save(_ times: [Date]) {
        calls = times
        UserDefaults.standard.set(times, forKey: "calls")
    }
}
