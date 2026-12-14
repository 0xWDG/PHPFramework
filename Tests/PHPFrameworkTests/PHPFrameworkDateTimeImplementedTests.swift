//
//  PHPFrameworkDateTimeImplementedTests.swift
//  PHPFramework
//
//  Created by Wesley de Groot on 28-06-26.
//  Copyright © 2016 WDGWV. All rights reserved.
//

import Foundation
@testable import PHPFramework
import XCTest

extension PHPFrameworkTests {
	func test_datetime_helpers_parse_and_format_dates() {
		XCTAssertTrue(php.checkdate(2, 29, 2024))
		XCTAssertFalse(php.checkdate(2, 29, 2023))

		let date = php.date_create_from_format("Y-m-d H:i:s", "2026-06-28 14:15:16")
		XCTAssertNotNil(date)
		XCTAssertEqual(date.map { php.date_format($0, "Y-m-d H:i:s") }, "2026-06-28 14:15:16")
	}

	func test_datetime_helpers_create_intervals() {
		let interval: DateComponents = php.date_interval_create_from_date_string(
			"2 years 3 months 4 days 5 hours 6 minutes 7 seconds"
		)

		XCTAssertEqual(interval.year, 2)
		XCTAssertEqual(interval.month, 3)
		XCTAssertEqual(interval.day, 4)
		XCTAssertEqual(interval.hour, 5)
		XCTAssertEqual(interval.minute, 6)
		XCTAssertEqual(interval.second, 7)
	}
}

extension PHPFrameworkTests {
	/// Verifies diagnostics are cleared by the next successful parse.
	func test_datetime_parse_diagnostics() {
		XCTAssertNil(php.date_parse_from_format("Y-m-d", "not a date"))
		XCTAssertEqual(php.date_get_last_errors()?["error_count"] as? Int, 1)
		XCTAssertEqual(php.date_parse_from_format("Y-m-d", "2024-06-21")?["day"], 21)
		XCTAssertNil(php.date_get_last_errors())
	}

	/// Verifies ISO week dates and replacement of wall-clock components.
	func test_datetime_week_and_clock_fields() throws {
		let original = try XCTUnwrap(php.date_create_from_format("Y-m-d H:i:s", "2024-06-21 17:18:19"))
		let monday = try XCTUnwrap(php.date_isodate_set(original, 2025, 1))
		XCTAssertEqual(php.date_format(monday, "Y-m-d H:i:s"), "2024-12-30 17:18:19")
		let updated = try XCTUnwrap(php.date_time_set(monday, 7, 8))
		XCTAssertEqual(php.date_format(updated, "H:i:s"), "07:08:00")
		XCTAssertEqual(php.date_interval_format(DateComponents(year: 2, day: 3), "%R%Y/%D %%"), "+02/03 %")
	}

	/// Verifies that changing a zone changes local time while preserving the original timestamp.
	func test_datetime_zoned_dates() throws {
		let paris = try XCTUnwrap(php.timezone_open("Europe/Paris"))
		let stamp = try XCTUnwrap(php.gmmktime(12, 0, 0, 6, 21, 2024))
		let local = php.date_timezone_set(php.date_timestamp_set(stamp), paris)
		XCTAssertEqual(php.date_timezone_get(local), paris)
		XCTAssertEqual(php.date_format(local, "H:i"), "14:00")
		XCTAssertEqual(php.date_timestamp_get(php.date_timestamp_set(local, -0.5).date), -1)
		XCTAssertEqual(php.date_timestamp_get(local.date), Int(stamp))
	}

	/// Verifies POSIX formatting, remaining text after parsing, and calendar field conventions.
	func test_datetime_posix_helpers() throws {
		let timestamp = try XCTUnwrap(php.gmmktime(0, 0, 0, 1, 1, 1970))
		XCTAssertEqual(timestamp, 0)
		XCTAssertEqual(php.gmstrftime("%Y-%m-%d %H:%M:%S %z", timestamp), "1970-01-01 00:00:00 +0000")
		let parsed = try XCTUnwrap(php.strptime("2024-06-21 remaining", "%Y-%m-%d"))
		XCTAssertEqual(parsed["tm_year"] as? Int, 124)
		XCTAssertEqual(parsed["tm_mon"] as? Int, 5)
		XCTAssertEqual(parsed["unparsed"] as? String, " remaining")
		XCTAssertEqual(php.localtime(timestamp).count, 9)
		XCTAssertNotNil(php.gettimeofday()["usec"])
	}

	/// Verifies solar event ordering and that polar days are reported separately from crossings.
	func test_datetime_solar_events() throws {
		let date = try XCTUnwrap(php.gmmktime(12, 0, 0, 6, 21, 2024))
		let events = try XCTUnwrap(php.date_sun_info(date, 52.37, 4.89))
		let sunrise = try XCTUnwrap(events["sunrise"]?.timestamp)
		let sunset = try XCTUnwrap(events["sunset"]?.timestamp)
		let transit = try XCTUnwrap(events["transit"]?.timestamp)
		XCTAssertLessThan(abs(sunrise - 1_718_939_888), 300)
		XCTAssertLessThan(sunrise, transit)
		XCTAssertLessThan(transit, sunset)
		XCTAssertEqual(php.date_sun_info(date, 80, 0)?["sunrise"], .alwaysAbove)
		XCTAssertNil(php.date_sunset(date, 80, 0))
		XCTAssertNil(php.date_sun_info(date, 100, 0))
	}

	/// Verifies relative parsing against an explicit base and common timezone location fields.
	func test_datetime_relative_and_location() throws {
		let base = try XCTUnwrap(php.gmmktime(12, 0, 0, 6, 21, 2024))
		let later = try XCTUnwrap(php.strtotime("2 weeks -3 days", base))
		XCTAssertEqual(php.gmdate("Y-m-d H:i:s", later), "2024-07-02 12:00:00")
		let yesterday = try XCTUnwrap(php.strtotime("1 day ago", base))
		XCTAssertEqual(php.gmdate("Y-m-d H:i:s", yesterday), "2024-06-20 12:00:00")
		XCTAssertEqual(php.strtotime("2024-06-21T12:00:00Z"), base)

		let amsterdam = try XCTUnwrap(php.timezone_open("Europe/Amsterdam"))
		let location = try XCTUnwrap(php.timezone_location_get(amsterdam))
		XCTAssertEqual(location["country_code"] as? String, "NL")
		XCTAssertEqual(try XCTUnwrap(location["latitude"] as? Double), 52.366_666, accuracy: 0.000_1)
		XCTAssertEqual(location["longitude"] as? Double, 4.9)
	}

	/// Verifies that a known zone returns transition states and its modern abbreviation can be resolved.
	func test_datetime_zone_data() throws {
		let paris = try XCTUnwrap(php.timezone_open("Europe/Paris"))
		let start = try XCTUnwrap(php.gmmktime(0, 0, 0, 1, 1, 2024))
		let end = try XCTUnwrap(php.gmmktime(0, 0, 0, 1, 1, 2025))
		let zoneStates = php.timezone_transitions_get(paris, start, end)
		XCTAssertEqual(zoneStates.compactMap { $0["offset"] as? Int }, [3_600, 7_200, 3_600])
		let date = Date(timeIntervalSince1970: start)
		let abbreviation = try XCTUnwrap(paris.abbreviation(for: date))
		XCTAssertNotNil(php.timezone_name_from_abbr(abbreviation, 3_600, false, at: date))
		XCTAssertFalse(php.timezone_version_get().isEmpty)
	}
}
