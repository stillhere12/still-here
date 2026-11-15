import Foundation

extension WorkHours {
    /// Monday-first index (0…6) of `date` in `calendar`.
    static func dayIndex(_ date: Date, _ calendar: Calendar) -> Int {
        (calendar.component(.weekday, from: date) + 5) % 7
    }

    /// Hours for weekday `index`; with "same every day" the hours come from Monday.
    public func hours(forDay index: Int) -> DayHours {
        let d = days[index]
        return sameEveryDay ? DayHours(on: d.on, start: days[0].start, end: days[0].end) : d
    }

    private func minutes(_ date: Date, _ calendar: Calendar) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    private func moment(_ dayStart: Date, minutes: Int, _ calendar: Calendar) -> Date {
        calendar.date(byAdding: .minute, value: minutes, to: dayStart) ?? dayStart
    }

    public func isWorking(at date: Date, calendar: Calendar = .current) -> Bool {
        guard enabled else { return true }
        let h = hours(forDay: Self.dayIndex(date, calendar))
        let m = minutes(date, calendar)
        return h.on && h.start <= m && m < h.end
    }

    /// End of the current working period; nil when not working or disabled.
    public func endOfWork(after date: Date, calendar: Calendar = .current) -> Date? {
        guard enabled, isWorking(at: date, calendar: calendar) else { return nil }
        let h = hours(forDay: Self.dayIndex(date, calendar))
        return moment(calendar.startOfDay(for: date), minutes: h.end, calendar)
    }

    /// The next start strictly after `date` within a week; nil when disabled.
    public func nextStart(after date: Date, calendar: Calendar = .current) -> Date? {
        guard enabled else { return nil }
        let today = calendar.startOfDay(for: date)
        for offset in 0...7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            let h = hours(forDay: Self.dayIndex(day, calendar))
            guard h.on, h.start < h.end else { continue }
            let start = moment(day, minutes: h.start, calendar)
            if start > date { return start }
        }
        return nil
    }
}
