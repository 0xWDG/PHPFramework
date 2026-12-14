//
// PHP Framework
// PHPFramework is a collection of the most common PHP functions, implemented in Swift.
//
// https://github.com/0xWDG/PHPFramework
//
// File:    PHPFrameworkDateTimeImplemented.swift
// Created: 28-JUN-2026
// Creator: Wesley de Groot | @0xWDG
// Issue:   #6 (DateTime Functions)
// Prefix:  PFDT

import Foundation

extension PHPFramework {
	public func checkdate(_ month: Int, _ day: Int, _ year: Int) -> Bool {
		var components = DateComponents()
		components.calendar = Calendar(identifier: .gregorian)
		components.year = year
		components.month = month
		components.day = day

		guard let date = components.date else {
			return false
		}

		let resolved = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
		return resolved.year == year && resolved.month == month && resolved.day == day
	}

	/// Adds calendar units using the framework's default time zone, preserving local time across calendar changes.
	public func date_add(_ date: Date, _ components: DateComponents) -> Date? {
		return phpDateCalendar.date(byAdding: components, to: date)
	}

	/// Subtracts the calendar units represented by an interval from a local date.
	/// - Returns: The adjusted date, or nil if any unit cannot be safely negated.
	public func date_sub(_ date: Date, _ components: DateComponents) -> Date? {
		let units: [Calendar.Component] = [.year, .month, .weekOfYear, .day, .hour, .minute, .second, .nanosecond]
		var inverted = DateComponents()
		for unit in units {
			guard let value = components.value(for: unit) else {
				continue
			}

			guard value > Int.min else {
				return nil
			}

			inverted.setValue(-value, for: unit)
		}

		return phpDateCalendar.date(byAdding: inverted, to: date)
	}

	/// Parses an absolute date or supported relative expression and records parser diagnostics.
	public func date_create(_ string: String = "now") -> Date? {
		return recordPHPDateParse(parsePHPDate(string))
	}

	public func date_create_immutable(_ string: String = "now") -> Date? {
		return date_create(string)
	}

	/// Parses a date using a PHP format string and records the last parse diagnostics.
	public func date_create_from_format(_ format: String, _ string: String) -> Date? {
		return recordPHPDateParse(phpDateFormatter(format).date(from: string))
	}

	public func date_create_immutable_from_format(_ format: String, _ string: String) -> Date? {
		return date_create_from_format(format, string)
	}

	/// Replaces the Gregorian calendar day while retaining the original local clock fields.
	public func date_date_set(_ date: Date, _ year: Int, _ month: Int, _ day: Int) -> Date? {
		var components = phpDateCalendar.dateComponents([.hour, .minute, .second], from: date)
		components.year = year
		components.month = month
		components.day = day
		return phpDateCalendar.date(from: components)
	}

	/// Returns the configured default time-zone identifier used for local calculations.
	public func date_default_timezone_get() -> String {
		return NSTimeZone.default.identifier
	}

	public func date_default_timezone_set(_ identifier: String) -> Bool {
		guard let timezone = TimeZone(identifier: identifier) else {
			return false
		}

		NSTimeZone.default = timezone
		return true
	}

	/// Breaks the distance between two dates into calendar units in the default time zone.
	public func date_diff(_ first: Date, _ second: Date) -> DateComponents {
		return phpDateCalendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: first, to: second)
	}

	public func date_format(_ date: Date, _ format: String) -> String {
		return phpDateFormatter(format).string(from: date)
	}

	/// Converts signed quantities such as `2 weeks -3 days` into calendar increments.
	/// Unrecognized expressions return empty components.
	public func date_interval_create_from_date_string(_ string: String) -> DateComponents {
		return phpRelativeComponents(string) ?? DateComponents()
	}

	public func date_modify(_ date: Date, _ interval: DateComponents) -> Date? {
		return date_add(date, interval)
	}

	/// Returns the offset from UTC in seconds, including daylight saving at the given date.
	public func date_offset_get(_ date: Date, _ timezone: TimeZone = NSTimeZone.default) -> Int {
		return timezone.secondsFromGMT(for: date)
	}

	/// Returns local calendar fields from a parsed date and updates the parser diagnostics.
	public func date_parse(_ string: String) -> [String: Int] {
		let date = recordPHPDateParse(parsePHPDate(string))
		let components = date.map {
			phpDateCalendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: $0)
		}

		return [
			"year": components?.year ?? 0,
			"month": components?.month ?? 0,
			"day": components?.day ?? 0,
			"hour": components?.hour ?? 0,
			"minute": components?.minute ?? 0,
			"second": components?.second ?? 0
		]
	}

	public func date(_ format: String, _ timestamp: TimeInterval? = nil) -> String {
		let date = Date(timeIntervalSince1970: timestamp ?? Date().timeIntervalSince1970)
		return phpDateFormatter(format).string(from: date)
	}

	/// Returns the local date fields for a Unix timestamp, with zero-based weekday and day of year.
	public func getdate(_ timestamp: TimeInterval? = nil) -> [String: Int] {
		let date = Date(timeIntervalSince1970: timestamp ?? Date().timeIntervalSince1970)
		let components = phpDateCalendar.dateComponents(
			[.year, .month, .day, .hour, .minute, .second, .weekday, .weekdayOrdinal],
			from: date
		)

		return [
			"seconds": components.second ?? 0,
			"minutes": components.minute ?? 0,
			"hours": components.hour ?? 0,
			"mday": components.day ?? 0,
			"wday": (components.weekday ?? 1) - 1,
			"mon": components.month ?? 0,
			"year": components.year ?? 0,
			"yday": phpDateCalendar.ordinality(of: .day, in: .year, for: date).map { $0 - 1 } ?? 0
		]
	}

	public func gmdate(_ format: String, _ timestamp: TimeInterval? = nil) -> String {
		let formatter = phpDateFormatter(format)
		formatter.timeZone = TimeZone(secondsFromGMT: 0)
		return formatter.string(from: Date(timeIntervalSince1970: timestamp ?? Date().timeIntervalSince1970))
	}

	public func idate(_ format: String, _ timestamp: TimeInterval? = nil) -> Int {
		return Int(date(format, timestamp)) ?? 0
	}

	public func microtime(_ asFloat: Bool = false) -> Any {
		let now = Date().timeIntervalSince1970
		if asFloat {
			return now
		}

		let seconds = floor(now)
		return String(format: "%.6f %.0f", now - seconds, seconds)
	}

	/// Interprets calendar fields in the default time zone and returns a Unix timestamp.
	// swiftlint:disable:next function_parameter_count
	public func mktime(
		_ hour: Int,
		_ minute: Int,
		_ second: Int,
		_ month: Int,
		_ day: Int,
		_ year: Int
	) -> TimeInterval {
		var components = DateComponents()
		components.calendar = phpDateCalendar
		components.year = year
		components.month = month
		components.day = day
		components.hour = hour
		components.minute = minute
		components.second = second
		return components.date?.timeIntervalSince1970 ?? 0
	}

	/// Parses a date or common English relative expression as a Unix timestamp.
	/// - Parameters:
	///   - string: An ISO-8601 date, supported numeric format, or relative phrase such as
	///     `tomorrow`, `next Friday`, or `2 weeks ago`.
	///   - baseTimestamp: The instant relative expressions apply to. Defaults to the current time.
	/// - Returns: The resulting timestamp, or nil if parsing fails.
	public func strtotime(_ string: String, _ baseTimestamp: TimeInterval? = nil) -> TimeInterval? {
		let base = baseTimestamp.map(Date.init(timeIntervalSince1970:)) ?? Date()
		return recordPHPDateParse(parsePHPDate(string, relativeTo: base))?.timeIntervalSince1970
	}

	public func time() -> Int {
		return Int(Date().timeIntervalSince1970)
	}

	public func timezone_identifiers_list() -> [String] {
		return TimeZone.knownTimeZoneIdentifiers
	}

	public func timezone_name_get(_ timezone: TimeZone) -> String {
		return timezone.identifier
	}

	public func timezone_open(_ identifier: String) -> TimeZone? {
		return TimeZone(identifier: identifier)
	}

	public func timezone_offset_get(_ timezone: TimeZone, _ date: Date = Date()) -> Int {
		return timezone.secondsFromGMT(for: date)
	}

	/// Returns the version of the time-zone data provided by Foundation.
	public func timezone_version_get() -> String {
		return TimeZone.timeZoneDataVersion
	}

	/// Gregorian calendar used for local PHP date calculations.
	private var phpDateCalendar: Calendar {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = NSTimeZone.default
		return calendar
	}

	/// Creates a locale-stable parser or formatter using the configured calendar zone.
	func phpDateFormatter(_ phpFormat: String, timeZone: TimeZone = NSTimeZone.default) -> DateFormatter {
		let formatter = DateFormatter()
		formatter.locale = Locale(identifier: "en_US_POSIX")
		formatter.timeZone = timeZone
		formatter.dateFormat = swiftDateFormat(fromPHP: phpFormat)
		return formatter
	}

	/// Publishes parse diagnostics on the calling thread so concurrent callers do not share errors.
	private func recordPHPDateParse(_ date: Date?) -> Date? {
		let diagnostics = Thread.current.threadDictionary
		let key = "PHPFramework.dateParseErrors"
		if date == nil {
			diagnostics[key] = [
				"warning_count": 0, "warnings": [Int: String](),
				"error_count": 1, "errors": [0: "Unable to parse the date"]
			]
		} else {
			diagnostics.removeObject(forKey: key)
		}

		return date
	}

	/// Parses absolute dates before resolving relative expressions against the supplied instant.
	private func parsePHPDate(_ input: String, relativeTo base: Date = Date()) -> Date? {
		let string = input.trimmingCharacters(in: .whitespacesAndNewlines)
		let numeric = string.hasPrefix("@") ? String(string.dropFirst()) : string
		if let timestamp = TimeInterval(numeric), timestamp.isFinite {
			return Date(timeIntervalSince1970: timestamp)
		}

		let iso8601 = ISO8601DateFormatter()
		for options: ISO8601DateFormatter.Options in [
			[.withInternetDateTime, .withFractionalSeconds], [.withInternetDateTime]
		] {
			iso8601.formatOptions = options
			if let date = iso8601.date(from: string) {
				return date
			}
		}

		let formats = ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd", "MM/dd/yyyy", "dd-MM-yyyy", "yyyy/MM/dd"]
		let formatter = DateFormatter()
		formatter.locale = Locale(identifier: "en_US_POSIX")
		formatter.timeZone = NSTimeZone.default
		for format in formats {
			formatter.dateFormat = format
			if let date = formatter.date(from: string) {
				return date
			}
		}

		return phpRelativeDate(string.lowercased(), from: base)
	}

	/// Resolves day names and signed calendar increments in the configured time zone.
	private func phpRelativeDate(_ string: String, from base: Date) -> Date? {
		guard base.timeIntervalSince1970.isFinite else {
			return nil
		}

		let calendar = phpDateCalendar
		let start = calendar.startOfDay(for: base)
		switch string {
		case "now":
			return base
		case "today", "midnight":
			return start
		case "tomorrow":
			return calendar.date(byAdding: .day, value: 1, to: start)
		case "yesterday":
			return calendar.date(byAdding: .day, value: -1, to: start)
		case "noon":
			return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: base)
		default:
			break
		}

		let tokens = string.split(whereSeparator: \.isWhitespace)
		if tokens.count == 2, ["last", "next"].contains(tokens[0]) {
			let names = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
			if let weekday = names.firstIndex(of: String(tokens[1])) {
				let current = calendar.component(.weekday, from: base) - 1
				let advance = (weekday - current + 6) % 7 + 1
				let retreat = (current - weekday + 6) % 7 + 1
				return calendar.date(byAdding: .day, value: tokens[0] == "next" ? advance : -retreat, to: start)
			}
		}

		return phpRelativeComponents(string).flatMap { calendar.date(byAdding: $0, to: base) }
	}

	/// Parses complete quantity-unit pairs and accumulates repeated units with overflow checks.
	private func phpRelativeComponents(_ string: String) -> DateComponents? {
		var tokens = string.lowercased().split { $0.isWhitespace || $0 == "," }
		let ago = tokens.last == "ago"
		if ago {
			tokens.removeLast()
		}

		guard !tokens.isEmpty, tokens.count.isMultiple(of: 2) else {
			return nil
		}

		let units: [Substring: Calendar.Component] = [
			"year": .year, "month": .month, "week": .weekOfYear, "day": .day,
			"hour": .hour, "minute": .minute, "second": .second
		]
		var components = DateComponents()
		for index in stride(from: 0, to: tokens.count, by: 2) {
			let unit = tokens[index + 1]
			let singular = unit.last == "s" ? unit.dropLast() : unit
			guard let component = units[singular], let number = phpRelativeQuantity(tokens[index]) else {
				return nil
			}

			let signed = number.multipliedReportingOverflow(by: ago ? -1 : 1)
			let total = (components.value(for: component) ?? 0).addingReportingOverflow(signed.partialValue)
			guard !signed.overflow, !total.overflow else {
				return nil
			}

			components.setValue(total.partialValue, for: component)
		}

		return components
	}

	/// Converts a quantity or relative direction to the calendar increment it represents.
	private func phpRelativeQuantity(_ token: Substring) -> Int? {
		switch token {
		case "next", "a", "an":
			return 1
		case "last":
			return -1
		default:
			return Int(token)
		}
	}

	private func swiftDateFormat(fromPHP format: String) -> String {
		let replacements: [Character: String] = [
			"Y": "yyyy", "y": "yy", "m": "MM", "n": "M", "d": "dd", "j": "d",
			"H": "HH", "G": "H", "h": "hh", "g": "h", "i": "mm", "s": "ss",
			"A": "a", "a": "a", "M": "MMM", "F": "MMMM", "D": "EEE", "l": "EEEE",
			"O": "Z", "P": "XXXXX", "U": "X"
		]

		return format.map { replacements[$0] ?? String($0) }.joined()
	}
}
