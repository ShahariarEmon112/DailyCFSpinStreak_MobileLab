//
//  StreakService.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Pure streak math: no internet, no Firebase. That makes it easy to test and
//  easy to explain.
//
//  THE "DAY KEY" IDEA
//  We write each day as a simple string "yyyy-MM-dd" in the USER'S LOCAL time zone.
//  Example: an Accepted submission at 01:30 on 13 Nov in Dhaka (UTC+6) is
//  still 12 Nov in UTC, but for the user it happened on "2026-11-13".
//  Using the local date makes the streak match the user's own calendar.
//

import Foundation

enum StreakService {
    /// One shared date formatter (creating a new DateFormatter every time is slow).
    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")   // fixed format, ignores the phone's language settings
        formatter.timeZone = TimeZone.autoupdatingCurrent       // always the user's current time zone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static var calendar: Calendar { Calendar.current }

    /// Date → "2026-11-13" (local time zone).
    static func dayKey(for date: Date) -> String {
        dayFormatter.string(from: date)
    }

    /// "2026-11-13" → Date (midnight in the local time zone).
    static func date(fromDayKey key: String) -> Date? {
        dayFormatter.date(from: key)
    }

    /// How many days in a row (ending today) the user has a verified solve.
    ///
    /// Small but important rule: if today isn't solved YET, the streak is still
    /// alive as long as yesterday was solved, because the user still has until
    /// midnight. So in that case we start counting from yesterday.
    static func currentStreak(verifiedDays: [String], today: Date = Date()) -> Int {
        let days = Set(verifiedDays)   // a Set makes "contains" checks fast
        var day = today

        if !days.contains(dayKey(for: day)) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }

        // Walk backwards one day at a time, counting while each day is in the set.
        var streak = 0
        while days.contains(dayKey(for: day)) {
            streak += 1
            guard let previousDay = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previousDay
        }
        return streak
    }

    /// The longest run of consecutive verified days ever.
    static func longestStreak(verifiedDays: [String]) -> Int {
        // Nice trick: "yyyy-MM-dd" strings sort in date order, so sorting the strings is enough.
        let dates = Set(verifiedDays).sorted().compactMap { date(fromDayKey: $0) }

        var longest = 0
        var currentRun = 0
        var lastDate: Date?

        for date in dates {
            // Is this date exactly one day after the previous one?
            if let lastDate,
               let nextDay = calendar.date(byAdding: .day, value: 1, to: lastDate),
               calendar.isDate(nextDay, inSameDayAs: date) {
                currentRun += 1          // yes: the run continues
            } else {
                currentRun = 1           // no: there was a gap, a new run starts here
            }
            longest = max(longest, currentRun)
            lastDate = date
        }
        return longest
    }
}
