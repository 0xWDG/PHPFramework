//
// PHP Framework
// PHPFramework is a collection of the most common PHP functions, implemented in Swift.
//
// https://github.com/0xWDG/PHPFramework
//
// File:    PHPFrameworkDateTime.swift
// Created: 24-JAN-2016
// Creator: Wesley de Groot | @0xWDG
// Issue:   #6 (DateTime Functions)
// Prefix:  PFDT

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
import PHPFrameworkPOSIX
#endif
import Foundation

/// A date paired with the time zone used to interpret its wall-clock fields.
public struct PHPZonedDate: Equatable, Sendable {
	/// The absolute instant represented by this value.
	public let date: Date

	/// The zone used for local calendar calculations.
	public let timeZone: TimeZone

	/// Associates an instant with a time zone without changing its timestamp.
	public init(_ date: Date, timeZone: TimeZone = NSTimeZone.default) {
		self.date = date
		self.timeZone = timeZone
	}
}

/// One event in the daily solar and twilight schedule.
public enum PHPSolarEvent: Equatable, Sendable {
	/// The event occurs at the given Unix timestamp.
	case timestamp(TimeInterval)

	/// The sun stays above the horizon or twilight threshold for the entire day.
	case alwaysAbove

	/// The sun stays below the horizon or twilight threshold for the entire day.
	case alwaysBelow

	/// Extracts the timestamp when the event occurs.
	public var timestamp: TimeInterval? {
		if case let .timestamp(value) = self {
			return value
		}

		return nil
	}
}

extension PHPFramework {
	/// Returns parser diagnostics from the most recent date parse on the calling thread.
	/// A successful parse clears the previous diagnostics.
	public func date_get_last_errors() -> [String: Any]? {
		return Thread.current.threadDictionary["PHPFramework.dateParseErrors"] as? [String: Any]
	}

	/// Expands PHP interval placeholders in a format string.
	/// - Parameters:
	///   - interval: Calendar components returned by an interval parser or date difference.
	///   - format: A template containing PHP placeholders such as `%Y`, `%m`, or `%d`.
	///   - totalDays: Number of whole days between the original dates, if available.
	/// - Returns: The expanded template, preserving unknown placeholders.
	public func date_interval_format(_ interval: DateComponents, _ format: String, totalDays: Int? = nil) -> String {
		let parts: [String: Int] = [
			"y": interval.year ?? 0, "m": interval.month ?? 0, "d": interval.day ?? 0,
			"h": interval.hour ?? 0, "i": interval.minute ?? 0, "s": interval.second ?? 0,
			"f": (interval.nanosecond ?? 0) / 1_000
		]
		let isNegative = parts.values.contains { $0 < 0 }
		var result = ""
		var characters = format.makeIterator()
		while let character = characters.next() {
			guard character == "%", let token = characters.next() else {
				result.append(character)
				continue
			}

			switch token {
			case "%":
				result.append("%")
			case "a":
				result += totalDays.map { String($0.magnitude) } ?? "(unknown)"
			case "r":
				result += isNegative ? "-" : ""
			case "R":
				result += isNegative ? "-" : "+"
			default:
				let lower = token.lowercased()
				guard let part = parts[lower] else {
					result += "%" + String(token)
					continue
				}

				let value = String(part.magnitude)
				let width = lower == "f" ? 6 : 2
				if token.isUppercase && value.count < width {
					result += String(repeating: "0", count: width - value.count)
				}
				result += value
			}
		}

		return result
	}

	/// Changes the date to an ISO week date while preserving the original local time.
	/// Monday is day 1 and Sunday is day 7. Out-of-range weeks and days roll over.
	public func date_isodate_set(_ date: Date, _ year: Int, _ week: Int, _ day: Int = 1) -> Date? {
		var calendar = Calendar(identifier: .iso8601)
		calendar.timeZone = NSTimeZone.default
		var components = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
		components.yearForWeekOfYear = year
		components.weekOfYear = week
		components.weekday = 2
		guard let monday = calendar.date(from: components), day > Int.min else {
			return nil
		}

		return calendar.date(byAdding: .day, value: day - 1, to: monday)
	}

	/// Parses a PHP-formatted date into local calendar components.
	/// - Returns: The parsed fields, or nil if the text cannot be parsed.
	public func date_parse_from_format(_ format: String, _ string: String) -> [String: Int]? {
		guard let date = date_create_from_format(format, string) else {
			return nil
		}

		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = NSTimeZone.default
		let fields = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
		return [
			"year": fields.year ?? 0, "month": fields.month ?? 0, "day": fields.day ?? 0,
			"hour": fields.hour ?? 0, "minute": fields.minute ?? 0, "second": fields.second ?? 0
		]
	}

	/// Returns sunrise, sunset, solar noon, and the endpoints of three twilight periods.
	/// - Parameters:
	///   - timestamp: An instant on the requested calendar day in the configured default time zone.
	///   - latitude: Latitude in degrees, positive north.
	///   - longitude: Longitude in degrees, positive east.
	/// - Returns: Solar events by name, or nil for invalid coordinates or timestamp.
	public func date_sun_info(
		_ timestamp: TimeInterval,
		_ latitude: Double,
		_ longitude: Double
	) -> [String: PHPSolarEvent]? {
		guard let day = PHPSolarDay(timestamp, latitude, longitude) else {
			return nil
		}

		let sunrise = day.crossing(zenith: 90 + 35.0 / 60, morning: true)
		let sunset = day.crossing(zenith: 90 + 35.0 / 60, morning: false)
		return [
			"sunrise": sunrise,
			"sunset": sunset,
			"transit": .timestamp(day.transit),
			"civil_twilight_begin": day.crossing(zenith: 96, morning: true),
			"civil_twilight_end": day.crossing(zenith: 96, morning: false),
			"nautical_twilight_begin": day.crossing(zenith: 102, morning: true),
			"nautical_twilight_end": day.crossing(zenith: 102, morning: false),
			"astronomical_twilight_begin": day.crossing(zenith: 108, morning: true),
			"astronomical_twilight_end": day.crossing(zenith: 108, morning: false)
		]
	}

	/// Estimates the morning horizon crossing for the requested day and coordinates.
	/// - Parameter zenith: Solar zenith in degrees, including atmospheric refraction.
	/// - Returns: A Unix timestamp, or nil if there is no crossing.
	public func date_sunrise(
		_ timestamp: TimeInterval,
		_ latitude: Double,
		_ longitude: Double,
		zenith: Double = 90 + 50.0 / 60
	) -> TimeInterval? {
		guard (0...180).contains(zenith) else {
			return nil
		}

		return PHPSolarDay(timestamp, latitude, longitude)?.crossing(zenith: zenith, morning: true).timestamp
	}

	/// Estimates the evening horizon crossing for the requested day and coordinates.
	/// - Parameter zenith: Solar zenith in degrees, including atmospheric refraction.
	/// - Returns: A Unix timestamp, or nil if there is no crossing.
	public func date_sunset(
		_ timestamp: TimeInterval,
		_ latitude: Double,
		_ longitude: Double,
		zenith: Double = 90 + 50.0 / 60
	) -> TimeInterval? {
		guard (0...180).contains(zenith) else {
			return nil
		}

		return PHPSolarDay(timestamp, latitude, longitude)?.crossing(zenith: zenith, morning: false).timestamp
	}

	/// Replaces local clock fields on a date using the configured default time zone.
	/// The calendar normalizes overflow into adjacent days.
	public func date_time_set(
		_ date: Date,
		_ hour: Int,
		_ minute: Int,
		_ second: Int = 0,
		_ microsecond: Int = 0
	) -> Date? {
		let nanoseconds = microsecond.multipliedReportingOverflow(by: 1_000)
		guard !nanoseconds.overflow else {
			return nil
		}

		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = NSTimeZone.default
		var components = calendar.dateComponents([.year, .month, .day], from: date)
		components.hour = hour
		components.minute = minute
		components.second = second
		components.nanosecond = nanoseconds.partialValue
		return calendar.date(from: components)
	}

	/// Returns whole seconds since 1970, rounding down for dates before the epoch.
	public func date_timestamp_get(_ date: Date) -> Int? {
		return Int(exactly: date.timeIntervalSince1970.rounded(.down))
	}

	/// Creates the instant represented by a Unix timestamp.
	public func date_timestamp_set(_ timestamp: TimeInterval) -> Date {
		return Date(timeIntervalSince1970: timestamp)
	}

	/// Updates a zoned date's timestamp while preserving its time zone.
	public func date_timestamp_set(_ date: PHPZonedDate, _ timestamp: TimeInterval) -> PHPZonedDate {
		return PHPZonedDate(date_timestamp_set(timestamp), timeZone: date.timeZone)
	}

	/// Returns the time zone associated with a date.
	public func date_timezone_get(_ date: PHPZonedDate) -> TimeZone {
		return date.timeZone
	}

	/// Views an absolute date in the requested time zone.
	public func date_timezone_set(_ date: Date, _ timeZone: TimeZone) -> PHPZonedDate {
		return PHPZonedDate(date, timeZone: timeZone)
	}

	/// Views a zoned date in a different time zone without changing the represented instant.
	public func date_timezone_set(_ date: PHPZonedDate, _ timeZone: TimeZone) -> PHPZonedDate {
		return date_timezone_set(date.date, timeZone)
	}

	/// Formats a zoned date using a PHP format string and its associated time zone.
	public func date_format(_ date: PHPZonedDate, _ format: String) -> String {
		return phpDateFormatter(format, timeZone: date.timeZone).string(from: date.date)
	}

	/// Returns the current time as seconds and microseconds since the Unix epoch,
	/// together with the local zone's minutes west of UTC and daylight saving status.
	public func gettimeofday() -> [String: Int] {
		let now = Date()
		let seconds = now.timeIntervalSince1970.rounded(.down)
		let timeZone = NSTimeZone.default
		return [
			"sec": Int(seconds),
			"usec": Int((now.timeIntervalSince1970 - seconds) * 1_000_000),
			"minuteswest": -timeZone.secondsFromGMT(for: now) / 60,
			"dsttime": timeZone.isDaylightSavingTime(for: now) ? 1 : 0
		]
	}

	/// Returns a fractional timestamp when requested, or the component dictionary otherwise.
	public func gettimeofday(_ asFloat: Bool) -> Any {
		if asFloat {
			return Date().timeIntervalSince1970
		}

		return gettimeofday()
	}

	/// Interprets calendar fields in UTC and returns the resulting Unix timestamp.
	/// Invalid fields that the Gregorian calendar cannot normalize return nil.
	// swiftlint:disable:next function_parameter_count
	public func gmmktime(
		_ hour: Int,
		_ minute: Int,
		_ second: Int,
		_ month: Int,
		_ day: Int,
		_ year: Int
	) -> TimeInterval? {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
		let fullYear: Int
		switch year {
		case 0...69:
			fullYear = 2000 + year
		case 70...100:
			fullYear = 1900 + year
		default:
			fullYear = year
		}

		let components = DateComponents(
			year: fullYear, month: month, day: day, hour: hour, minute: minute, second: second
		)
		return calendar.date(from: components)?.timeIntervalSince1970
	}

	/// Returns POSIX broken-down local time as nine values ordered from `tm_sec` through `tm_isdst`.
	public func localtime(_ timestamp: TimeInterval? = nil) -> [Int] {
		let date = timestamp.map(Date.init(timeIntervalSince1970:)) ?? Date()
		let components = phpLocalTime(date, in: NSTimeZone.default)
		return [components.tm_sec, components.tm_min, components.tm_hour, components.tm_mday, components.tm_mon,
				components.tm_year, components.tm_wday, components.tm_yday, components.tm_isdst].map(Int.init)
	}

	/// Returns broken-down local time keyed by POSIX field names when requested.
	public func localtime(_ timestamp: TimeInterval?, _ associative: Bool) -> Any {
		let values = localtime(timestamp)
		if associative {
			let names = ["tm_sec", "tm_min", "tm_hour", "tm_mday", "tm_mon", "tm_year", "tm_wday", "tm_yday", "tm_isdst"]
			return Dictionary(uniqueKeysWithValues: zip(names, values))
		}

		return values
	}

	/// Formats local time using POSIX directives and the current C locale.
	public func strftime(_ format: String, _ timestamp: TimeInterval? = nil) -> String? {
		return phpPOSIXFormat(format, timestamp, in: NSTimeZone.default)
	}

	/// Formats UTC time using POSIX directives and the current C locale.
	public func gmstrftime(_ format: String, _ timestamp: TimeInterval? = nil) -> String? {
		return phpPOSIXFormat(format, timestamp, in: TimeZone(secondsFromGMT: 0) ?? .current)
	}

	/// Parses POSIX calendar fields and returns the remaining unparsed text under `unparsed`.
	/// - Returns: A dictionary of POSIX `tm_*` keys and the remaining text, or nil if the format did not match.
	public func strptime(_ text: String, _ format: String) -> [String: Any]? {
		var fields = tm()
		return text.withCString { input in
			guard let end = phpPOSIXParse(input, format, &fields) else {
				return nil
			}

			return [
				"tm_sec": Int(fields.tm_sec), "tm_min": Int(fields.tm_min), "tm_hour": Int(fields.tm_hour),
				"tm_mday": Int(fields.tm_mday), "tm_mon": Int(fields.tm_mon), "tm_year": Int(fields.tm_year),
				"tm_wday": Int(fields.tm_wday), "tm_yday": Int(fields.tm_yday), "unparsed": String(cString: end)
			]
		}
	}

	/// Groups known IANA zones by their abbreviations at the supplied instant.
	/// Each entry includes the identifier, UTC offset in seconds, and daylight saving status.
	public func timezone_abbreviations_list(_ date: Date = Date()) -> [String: [[String: Any]]] {
		var result: [String: [[String: Any]]] = [:]
		for identifier in TimeZone.knownTimeZoneIdentifiers {
			guard let zone = TimeZone(identifier: identifier), let abbreviation = zone.abbreviation(for: date) else {
				continue
			}

			result[abbreviation.lowercased(), default: []].append([
				"timezone_id": identifier, "offset": zone.secondsFromGMT(for: date),
				"dst": zone.isDaylightSavingTime(for: date)
			])
		}

		return result
	}

	/// Finds an IANA zone matching an abbreviation and optional offset and daylight saving filters.
	/// The optional reference date defaults to the current instant.
	public func timezone_name_from_abbr(
		_ abbreviation: String,
		_ offset: Int = -1,
		_ isDST: Bool? = nil,
		at date: Date = Date()
	) -> String? {
		let upper = abbreviation.uppercased()
		let preferred = TimeZone.abbreviationDictionary[upper].flatMap(TimeZone.init(identifier:))
		let candidates = [preferred].compactMap { $0 } + TimeZone.knownTimeZoneIdentifiers.compactMap {
			TimeZone(identifier: $0)
		}
		return candidates.first { zone in
			let abbreviationMatches = abbreviation.isEmpty || zone == preferred || zone.abbreviation(for: date) == upper
			return abbreviationMatches && (offset == -1 || zone.secondsFromGMT(for: date) == offset)
				&& (isDST == nil || zone.isDaylightSavingTime(for: date) == isDST)
		}?.identifier
	}

	/// Looks up a zone's representative location in the host or bundled IANA zone table.
	/// - Returns: Country code, decimal latitude and longitude, and optional comments.
	///   Returns nil when the identifier has no location row.
	public func timezone_location_get(_ zone: TimeZone) -> [String: Any]? {
		let systemTable = URL(fileURLWithPath: "/usr/share/zoneinfo/zone.tab")
		let bundledTable = Bundle.module.url(forResource: "zone", withExtension: "tab")
		for url in [systemTable, bundledTable].compactMap({ $0 }) {
			if let table = try? String(contentsOf: url, encoding: .utf8),
			   let location = phpZoneLocation(zone, in: table) {
				return location
			}
		}

		return nil
	}

	/// Reads country, coordinates, and comments for a canonical identifier in an IANA table.
	private func phpZoneLocation(_ zone: TimeZone, in table: String) -> [String: Any]? {
		for row in table.split(whereSeparator: \.isNewline) where row.first != "#" {
			let columns = row.split(separator: "\t", maxSplits: 3)
			guard columns.count >= 3, columns[2] == zone.identifier else {
				continue
			}

			let coordinates = columns[1].dropFirst()
			guard let split = coordinates.firstIndex(where: { $0 == "+" || $0 == "-" }),
				  let latitude = phpZoneCoordinate(columns[1][..<split], degreeDigits: 2),
				  let longitude = phpZoneCoordinate(columns[1][split...], degreeDigits: 3) else {
				return nil
			}

			return [
				"country_code": String(columns[0]), "latitude": latitude, "longitude": longitude,
				"comments": columns.count > 3 ? String(columns[3]) : ""
			]
		}

		return nil
	}

	/// Lists the starting zone state and offset transitions exposed by Foundation within a Unix timestamp range.
	/// The upper boundary is exclusive. The default range spans 1970 through 2099.
	public func timezone_transitions_get(
		_ zone: TimeZone,
		_ start: TimeInterval = 0,
		_ end: TimeInterval = 4_102_444_800
	) -> [[String: Any]] {
		guard start.isFinite, end.isFinite, start < end else {
			return []
		}

		var cursor = Date(timeIntervalSince1970: start)
		let limit = Date(timeIntervalSince1970: end)
		var transitions = [phpZoneState(zone, at: cursor)]
		while let next = zone.nextDaylightSavingTimeTransition(after: cursor), next > cursor, next < limit {
			transitions.append(phpZoneState(zone, at: next))
			cursor = next
		}

		return transitions
	}

	/// Converts the signed ISO 6709 coordinates used in the IANA table to decimal degrees.
	private func phpZoneCoordinate(_ text: Substring, degreeDigits: Int) -> Double? {
		let digits = text.dropFirst()
		let remainder = digits.dropFirst(degreeDigits)
		guard [2, 4].contains(remainder.count),
			  let degrees = Double(digits.prefix(degreeDigits)), let minutes = Double(remainder.prefix(2)) else {
			return nil
		}

		let seconds = Double(remainder.dropFirst(2)) ?? 0
		let value = degrees + minutes / 60 + seconds / 3_600
		return text.first == "-" ? -value : value
	}

	/// Describes the zone in effect at a transition or at the range's lower boundary.
	private func phpZoneState(_ zone: TimeZone, at date: Date) -> [String: Any] {
		let formatter = ISO8601DateFormatter()
		return [
			"ts": date.timeIntervalSince1970, "time": formatter.string(from: date),
			"offset": zone.secondsFromGMT(for: date), "isdst": zone.isDaylightSavingTime(for: date),
			"abbr": zone.abbreviation(for: date) ?? zone.identifier
		]
	}

	/// Builds C time fields for the requested calendar zone without modifying the process's POSIX time zone.
	private func phpLocalTime(_ date: Date, in zone: TimeZone) -> tm {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = zone
		let values = calendar.dateComponents([.year, .month, .day, .weekday, .hour, .minute, .second], from: date)
		var fields = tm()
		fields.tm_year = Int32(clamping: (values.year ?? 1900) - 1900)
		fields.tm_mon = Int32((values.month ?? 1) - 1)
		fields.tm_mday = Int32(values.day ?? 0)
		fields.tm_wday = Int32((values.weekday ?? 1) - 1)
		fields.tm_yday = Int32((calendar.ordinality(of: .day, in: .year, for: date) ?? 1) - 1)
		fields.tm_hour = Int32(values.hour ?? 0)
		fields.tm_min = Int32(values.minute ?? 0)
		fields.tm_sec = Int32(values.second ?? 0)
		fields.tm_isdst = zone.isDaylightSavingTime(for: date) ? 1 : 0
		fields.tm_gmtoff = zone.secondsFromGMT(for: date)
		return fields
	}

	/// Invokes the host POSIX formatter with a buffer that grows to fit localized output.
	private func phpPOSIXFormat(_ format: String, _ timestamp: TimeInterval?, in zone: TimeZone) -> String? {
		guard !format.isEmpty else {
			return ""
		}

		let date = timestamp.map(Date.init(timeIntervalSince1970:)) ?? Date()
		guard date.timeIntervalSince1970.isFinite else {
			return nil
		}

		var fields = phpLocalTime(date, in: zone)
		let resolvedFormat = phpPOSIXZoneFormat(format, date: date, zone: zone)
		var capacity = 128
		while capacity <= 1_048_576 {
			var buffer = [CChar](repeating: 0, count: capacity)
			#if canImport(Darwin)
			let size = Darwin.strftime(&buffer, capacity, resolvedFormat, &fields)
			#elseif canImport(Glibc)
			let size = Glibc.strftime(&buffer, capacity, resolvedFormat, &fields)
			#endif
			if size > 0 {
				return String(bytes: buffer.prefix(size).map { UInt8(bitPattern: $0) }, encoding: .utf8)
			}

			capacity *= 2
		}

		return nil
	}

	/// Expands zone-dependent directives using Foundation's zone instead of the host C library's process zone.
	private func phpPOSIXZoneFormat(_ format: String, date: Date, zone: TimeZone) -> String {
		let offset = zone.secondsFromGMT(for: date)
		let minutes = abs(offset) / 60
		let sign = offset < 0 ? "-" : "+"
		let numericOffset = String(format: "%@%02d%02d", sign, minutes / 60, minutes % 60)
		let name = zone.abbreviation(for: date) ?? zone.identifier
		let escapedName = name.replacingOccurrences(of: "%", with: "%%")
		let seconds = String(format: "%.0f", date.timeIntervalSince1970.rounded(.down))
		let substitutions: [Character: String] = [
			"z": numericOffset, "Z": escapedName, "s": seconds,
			"+": "%a %b %e %T " + escapedName + " %Y"
		]
		var result = ""
		var characters = format.makeIterator()
		while let character = characters.next() {
			if character == "%", let directive = characters.next() {
				result += substitutions[directive] ?? "%" + String(directive)
			} else {
				result.append(character)
			}
		}

		return result
	}

	/// Delegates parsing to the host C library with its active locale.
	private func phpPOSIXParse(
		_ input: UnsafePointer<CChar>,
		_ format: String,
		_ fields: inout tm
	) -> UnsafeMutablePointer<CChar>? {
		#if canImport(Darwin)
		return Darwin.strptime(input, format, &fields)
		#elseif canImport(Glibc)
		return format.withCString { phpframework_strptime(input, $0, &fields) }
		#endif
	}
}

/// Estimates solar coordinates using NOAA's fractional-year equations.
/// - SeeAlso: [NOAA solar equations](https://www.gml.noaa.gov/grad/solcalc/solareqns.PDF)
private struct PHPSolarDay {
	/// Unix timestamp of apparent solar noon.
	let transit: TimeInterval

	/// Latitude of the observation point in radians.
	let latitude: Double

	/// Angular distance of the sun from the celestial equator, in radians.
	let declination: Double

	/// Builds the shared solar geometry for the local calendar day containing the supplied timestamp.
	init?(_ timestamp: TimeInterval, _ latitude: Double, _ longitude: Double) {
		guard timestamp.isFinite, (-90...90).contains(latitude), (-180...180).contains(longitude) else {
			return nil
		}

		let date = Date(timeIntervalSince1970: timestamp)
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = NSTimeZone.default
		let day = calendar.dateComponents([.era, .year, .month, .day], from: date)
		calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
		guard let midnight = calendar.date(from: day), let ordinal = calendar.ordinality(of: .day, in: .year, for: midnight),
			  let yearLength = calendar.range(of: .day, in: .year, for: midnight)?.count else {
			return nil
		}

		let angle = 2 * Double.pi * Double(ordinal - 1) / Double(yearLength)
		let cosine = cos(angle)
		let sine = sin(angle)
		let cosineDouble = cos(2 * angle)
		let sineDouble = sin(2 * angle)
		let correction = 229.18 * (0.000075 + 0.001868 * cosine - 0.032077 * sine
			- 0.014615 * cosineDouble - 0.040849 * sineDouble)
		let solarNoonMinutes = 720 - 4 * longitude - correction
		self.transit = midnight.timeIntervalSince1970 + solarNoonMinutes * 60
		self.latitude = latitude * .pi / 180
		self.declination = 0.006918 - 0.399912 * cosine + 0.070257 * sine - 0.006758 * cosineDouble
			+ 0.000907 * sineDouble - 0.002697 * cos(3 * angle) + 0.00148 * sin(3 * angle)
	}

	/// Converts the hour angle at the requested zenith to an event around solar noon.
	func crossing(zenith: Double, morning: Bool) -> PHPSolarEvent {
		let threshold = cos(zenith * .pi / 180)
		let term = sin(latitude) * sin(declination)
		let scale = cos(latitude) * cos(declination)
		let cosine = (threshold - term) / scale
		if cosine < -1 {
			return .alwaysAbove
		}
		if cosine > 1 {
			return .alwaysBelow
		}

		let seconds = acos(cosine) * 180 / .pi * 240
		return .timestamp(transit + (morning ? -seconds : seconds))
	}
}
