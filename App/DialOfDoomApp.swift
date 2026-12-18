import SwiftUI

@main
struct DialOfDoomApp: App {
    var body: some Scene {
        WindowGroup { HomeView().preferredColorScheme(.dark).tint(.red) }
    }
}

struct HomeView: View {
    @StateObject private var phone = DoomPhone()
    @AppStorage("startMinute") private var startMinute = 21 * 60
    @AppStorage("endMinute") private var endMinute = 2 * 60
    @AppStorage("count") private var count = 6
    @AppStorage("gapMinutes") private var gapMinutes = 15
    @AppStorage("answered") private var answered = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            content(active: phone.isActive(at: context.date), rung: phone.rung(at: context.date))
        }
        .alert("Dial of Doom", isPresented: Binding(
            get: { phone.message != nil }, set: { if !$0 { phone.message = nil } })) {
            Button("Oké", role: .cancel) {}
        } message: { Text(phone.message ?? "") }
        .fullScreenCover(isPresented: $answered) { ChallengeView() }
    }

    private func content(active: Bool, rung: Int) -> some View {
        ScrollView {
            VStack(spacing: 24) {
                Text("DIAL OF DOOM").font(.system(.largeTitle, design: .serif, weight: .black))
                Button {
                    if active { phone.deactivate() } else {
                        Task {
                            await phone.activate(startMinute: startMinute, endMinute: endMinute,
                                                 count: count, gapMinutes: gapMinutes)
                        }
                    }
                } label: { DialView(active: active) }
                .buttonStyle(.plain)
                .disabled(phone.busy)
                .accessibilityLabel(active ? "Telefoon uitzetten" : "Telefoon activeren")

                VStack(spacing: 4) {
                    Text(active ? "De telefoon is actief" : "De telefoon staat uit").font(.title3.bold())
                    Text(status(active: active, rung: rung)).foregroundStyle(.secondary)
                }

                VStack(spacing: 14) {
                    DatePicker("Vanaf", selection: time($startMinute), displayedComponents: .hourAndMinute)
                    DatePicker("Tot", selection: time($endMinute), displayedComponents: .hourAndMinute)
                    Stepper("Belt \(count) keer", value: $count, in: 1...12)
                    Stepper("Minstens \(gapMinutes) min ertussen", value: $gapMinutes, in: 5...60, step: 5)
                }
                .padding()
                .background(.white.opacity(0.08), in: .rect(cornerRadius: 18))
                .disabled(active || phone.busy)
                .opacity(active ? 0.45 : 1)

                Button("Test: bel over 15 seconden") { Task { await phone.test() } }
                    .disabled(active || phone.busy)
                Text("Een adje mag altijd water zijn. Wie rijdt, drinkt niet.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity)
        }
        .background(Color(red: 0.07, green: 0.03, blue: 0.04).ignoresSafeArea())
    }

    private func status(active: Bool, rung: Int) -> String {
        if active { return "Al \(rung) van \(phone.calls.count) keer gebeld" }
        return phone.calls.isEmpty ? "Tik op de schijf om te activeren" : "Alle oproepen zijn geweest"
    }

    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: minutes.wrappedValue / 60,
                                      minute: minutes.wrappedValue % 60, second: 0, of: .now) ?? .now
            },
            set: {
                let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
                minutes.wrappedValue = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            })
    }
}

/// Draaischijf van een oude telefoon.
struct DialView: View {
    let active: Bool

    var body: some View {
        ZStack {
            Circle().fill(active ? Color.red : Color(white: 0.22))
            ForEach(0..<10, id: \.self) { i in
                let angle = Double(i) * 30 * .pi / 180 - .pi / 2
                Circle().fill(.black.opacity(0.75)).frame(width: 42, height: 42)
                    .overlay(Text("\((i + 1) % 10)").font(.headline).foregroundStyle(.white))
                    .offset(x: cos(angle) * 96, y: sin(angle) * 96)
            }
            Circle().fill(.black.opacity(0.85)).frame(width: 120, height: 120)
            Text(active ? "AAN" : "UIT").font(.title.weight(.black)).foregroundStyle(active ? .red : .gray)
        }
        .frame(width: 260, height: 260)
        .shadow(color: active ? .red.opacity(0.6) : .clear, radius: 30)
        .animation(.easeInOut, value: active)
    }
}

struct ChallengeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var challenge = [
        "Doe een adje!", "Doe een adje!", "Doe een adje!",
        "Kies iemand anders die een adje doet.",
        "Iedereen doet een adje!",
        "Doe samen met je linkerbuur een adje.",
        "Geluk gehad: drink een glas water.",
    ].randomElement()!

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            Image(systemName: "phone.fill").font(.system(size: 80))
            Text(challenge).font(.system(.largeTitle, design: .serif, weight: .black))
                .multilineTextAlignment(.center)
            Spacer()
            Button("Gedaan") { dismiss() }
                .font(.title2.bold()).buttonStyle(.borderedProminent).tint(.black)
        }
        .foregroundStyle(.white)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.red.ignoresSafeArea())
    }
}
