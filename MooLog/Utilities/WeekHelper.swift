//
//  WeekHelper.swift
//  MooLog
//

import Foundation

enum WeekHelper {
    static func weekInfo(for date: Date = .now, calendar: Calendar = .current) -> (label: String, year: Int, week: Int) {
        var cal = calendar
        cal.firstWeekday = 2
        cal.minimumDaysInFirstWeek = 4

        let year = cal.component(.yearForWeekOfYear, from: date)
        let week = cal.component(.weekOfYear, from: date)
        let label = String(format: "%d-W%02d", year, week)
        return (label, year, week)
    }

    static func previousWeekInfo(before report: WeeklyReport, calendar: Calendar = .current) -> (label: String, year: Int, week: Int)? {
        weekInfo(before: report, offset: 1, calendar: calendar)
    }

    static func weekInfo(
        before report: WeeklyReport,
        offset weeks: Int,
        calendar: Calendar = .current
    ) -> (label: String, year: Int, week: Int)? {
        guard weeks > 0 else {
            return (report.weekLabel, report.year, report.weekOfYear)
        }

        var cal = calendar
        cal.firstWeekday = 2
        cal.minimumDaysInFirstWeek = 4

        var components = DateComponents()
        components.weekOfYear = report.weekOfYear
        components.yearForWeekOfYear = report.year
        components.weekday = 2

        guard let monday = cal.date(from: components),
              let targetMonday = cal.date(byAdding: .weekOfYear, value: -weeks, to: monday) else {
            return nil
        }
        return weekInfo(for: targetMonday, calendar: cal)
    }

    static func weekStartDate(for report: WeeklyReport, calendar: Calendar = .current) -> Date? {
        var cal = calendar
        cal.firstWeekday = 2
        cal.minimumDaysInFirstWeek = 4

        var components = DateComponents()
        components.weekOfYear = report.weekOfYear
        components.yearForWeekOfYear = report.year
        components.weekday = 2

        return cal.date(from: components)
    }

    static func weekEndDate(for report: WeeklyReport, calendar: Calendar = .current) -> Date? {
        guard let monday = weekStartDate(for: report, calendar: calendar) else { return nil }
        var cal = calendar
        cal.firstWeekday = 2
        cal.minimumDaysInFirstWeek = 4
        return cal.date(byAdding: .day, value: 6, to: monday)
    }

    static func sortedReports(_ reports: [WeeklyReport]) -> [WeeklyReport] {
        reports.sorted {
            if $0.year != $1.year { return $0.year > $1.year }
            return $0.weekOfYear > $1.weekOfYear
        }
    }

    static func findReport(forWeekLabel label: String, in reports: [WeeklyReport]) -> WeeklyReport? {
        reports.first { $0.weekLabel == label }
    }

    static func previousReport(before report: WeeklyReport, in reports: [WeeklyReport]) -> WeeklyReport? {
        guard let info = previousWeekInfo(before: report) else { return nil }
        return findReport(forWeekLabel: info.label, in: reports)
    }

    static func reportsForProject(_ project: Project) -> [WeeklyReport] {
        sortedReports(project.reports)
    }

    static func latestReport(
        in reports: [WeeklyReport],
        relativeTo date: Date = .now,
        calendar: Calendar = .current
    ) -> WeeklyReport? {
        guard !reports.isEmpty else { return nil }

        return reports.min { lhs, rhs in
            let lhsDistance = distanceFrom(date, to: lhs, calendar: calendar)
            let rhsDistance = distanceFrom(date, to: rhs, calendar: calendar)
            if lhsDistance != rhsDistance {
                return lhsDistance < rhsDistance
            }
            if lhs.year != rhs.year { return lhs.year > rhs.year }
            return lhs.weekOfYear > rhs.weekOfYear
        }
    }

    private static func distanceFrom(
        _ date: Date,
        to report: WeeklyReport,
        calendar: Calendar
    ) -> TimeInterval {
        guard let start = weekStartDate(for: report, calendar: calendar),
              let end = weekEndDate(for: report, calendar: calendar) else {
            return .infinity
        }
        if date >= start && date <= end {
            return 0
        }
        let reference = date < start ? start : end
        return abs(date.timeIntervalSince(reference))
    }

    static func weekDateRangeLabel(for report: WeeklyReport, calendar: Calendar = .current) -> String {
        guard let start = weekStartDate(for: report, calendar: calendar),
              let end = weekEndDate(for: report, calendar: calendar) else {
            return report.weekLabel
        }
        let startMonth = calendar.component(.month, from: start)
        let startDay = calendar.component(.day, from: start)
        let endMonth = calendar.component(.month, from: end)
        let endDay = calendar.component(.day, from: end)
        if startMonth == endMonth {
            return "\(startMonth)/\(startDay)–\(endDay)"
        }
        return "\(startMonth)/\(startDay)–\(endMonth)/\(endDay)"
    }

    static func weekDisplayTitle(for report: WeeklyReport, calendar: Calendar = .current) -> String {
        "\(report.weekLabel)（\(weekDateRangeLabel(for: report, calendar: calendar))）"
    }

    static func chineseFullDate(from date: Date, calendar: Calendar = .current) -> String {
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        return "\(year)年\(month)月\(day)日"
    }
}
