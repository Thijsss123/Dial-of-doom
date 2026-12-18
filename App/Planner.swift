import Foundation

/// Kiest de geheime belmomenten. Bewust zonder iOS-onderdelen, zodat dit los te testen is.
enum Planner {
    enum Failure: Error, Equatable { case doesNotFit }

    /// De lopende of eerstvolgende periode. Een einde vóór het begin betekent: na middernacht.
    static func window(startMinute: Int, endMinute: Int, now: Date,
                       calendar: Calendar = .current) -> DateInterval? {
        let today = calendar.startOfDay(for: now)
        let earliest = now.addingTimeInterval(60)
        for offset in -1...1 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let endDay = calendar.date(byAdding: .day, value: endMinute <= startMinute ? 1 : 0, to: day),
                  let start = calendar.date(bySettingHour: startMinute / 60, minute: startMinute % 60, second: 0, of: day),
                  let end = calendar.date(bySettingHour: endMinute / 60, minute: endMinute % 60, second: 0, of: endDay)
            else { continue }
            if end > earliest { return DateInterval(start: max(start, earliest), end: end) }
        }
        return nil
    }

    /// Willekeurige momenten met minstens `gap` seconden ertussen.
    static func times(in window: DateInterval, count: Int, gap: TimeInterval) throws -> [Date] {
        let slack = window.duration - Double(count - 1) * gap
        guard count > 0, slack >= 0 else { throw Failure.doesNotFit }
        return (0..<count).map { _ in Double.random(in: 0...slack) }.sorted().enumerated()
            .map { window.start.addingTimeInterval($0.element + Double($0.offset) * gap) }
    }
}
