import Foundation

func check(_ ok: Bool, _ name: String) {
    print(ok ? "OK   \(name)" : "FOUT \(name)")
    if !ok { exit(1) }
}
var cal = Calendar(identifier: .gregorian)
cal.timeZone = TimeZone(identifier: "Europe/Brussels")!
func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
    cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h, minute: m))!
}
func win(_ now: Date, _ s: Int = 21 * 60, _ e: Int = 2 * 60) -> DateInterval? {
    Planner.window(startMinute: s, endMinute: e, now: now, calendar: cal)
}
check(win(at(18, 15)) == DateInterval(start: at(18, 21), end: at(19, 2)), "periode later vandaag, over middernacht")
check(win(at(19, 0, 30)) == DateInterval(start: at(19, 0, 31), end: at(19, 2)), "geactiveerd na middernacht")
check(win(at(19, 3)) == DateInterval(start: at(19, 21), end: at(20, 2)), "periode voorbij, volgende avond")
check(win(at(18, 20), 14 * 60, 18 * 60) == DateInterval(start: at(19, 14), end: at(19, 18)), "overdag, volgende dag")

let w = win(at(18, 15))!
for _ in 0..<5000 {
    let t = try Planner.times(in: w, count: 6, gap: 900)
    let gapsOK = zip(t, t.dropFirst()).allSatisfy { $1.timeIntervalSince($0) >= 899.99 }
    if t.count != 6 || !gapsOK || t[0] < w.start || t[5] > w.end.addingTimeInterval(0.01) { check(false, "momenten") }
}
check(true, "5000 x momenten binnen periode met tussentijd")
do {
    _ = try Planner.times(in: DateInterval(start: at(18, 21), duration: 1800), count: 6, gap: 900)
    check(false, "te veel oproepen")
} catch { check(true, "te veel oproepen geweigerd") }
