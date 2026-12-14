//
//  PHPFrameworkArrayFunctionsImplementedTests.swift
//  PHPFramework
//
//  Created by Wesley de Groot on 28-06-26.
//  Copyright © 2016 WDGWV. All rights reserved.
//

@testable import PHPFramework
import XCTest

extension PHPFrameworkTests {
	func test_array_helpers_return_expected_values() {
		XCTAssertEqual(php.array_chunk([1, 2, 3, 4, 5], 2), [[1, 2], [3, 4], [5]])
		XCTAssertEqual(php.array_combine(["a", "b"], [1, 2]), ["a": 1, "b": 2])
		XCTAssertEqual(php.array_count_values(["a", "b", "a"]), ["a": 2, "b": 1])
		XCTAssertEqual(php.array_fill(2, 3, "x"), [2: "x", 3: "x", 4: "x"])
		XCTAssertEqual(php.array_reverse([1, 2, 3]), [3, 2, 1])
		XCTAssertEqual(php.array_unique([1, 2, 1, 3, 2]), [1, 2, 3])
	}

	func test_array_helpers_handle_edges_without_crashing() {
		XCTAssertEqual(php.array_chunk([1, 2, 3], 0), [])
		XCTAssertEqual(php.array_slice([1, 2, 3], -2), [2, 3])
		XCTAssertEqual(php.array_splice([1, 2, 3], 10, 2, [4]), [1, 2, 3, 4])
		XCTAssertEqual(php.range(5, 1, 2), [5, 3, 1])
	}

	/// Checks the original array overload, including the empty-array sentinel.
	func test_end_reads_the_last_element() {
		XCTAssertEqual(php.end([1, 2, 3]) as? Int, 3)
		XCTAssertEqual(php.end([Any]()) as? Bool, false)
	}

	/// Exercises comparator-based matches across multiple comparison dictionaries.
	func test_array_comparison_callbacks() {
		let first = ["a": "Apple", "b": "Banana", "c": "Cherry"]
		let second = ["b": "banana", "C": "Cherry"]
		let third = ["b": "BANANA", "C": "cherry"]
		let compare: (String, String) -> Int = { $0.caseInsensitiveCompare($1).rawValue }

		XCTAssertEqual(php.array_diff_assoc(first, second), first)
		XCTAssertEqual(php.array_diff_uassoc(first, second, compareKeys: compare), ["a": "Apple", "b": "Banana"])
		XCTAssertEqual(php.array_diff_ukey(first, second, compareKeys: compare), ["a": "Apple"])
		XCTAssertEqual(php.array_udiff_assoc(first, second, compareValues: compare), ["a": "Apple", "c": "Cherry"])
		XCTAssertEqual(
			php.array_udiff_uassoc(first, second, compareValues: compare, compareKeys: compare),
			["a": "Apple"]
		)
		XCTAssertEqual(php.array_intersect_assoc(first, second), [:])
		XCTAssertEqual(php.array_intersect_uassoc(first, second, compareKeys: compare), ["c": "Cherry"])
		XCTAssertEqual(php.array_intersect_ukey(first, second, compareKeys: compare), ["b": "Banana", "c": "Cherry"])
		XCTAssertEqual(php.array_uintersect_assoc(first, second, compareValues: compare), ["b": "Banana"])
		XCTAssertEqual(
			php.array_uintersect_uassoc(first, second, third, compareValues: compare, compareKeys: compare),
			["b": "Banana", "c": "Cherry"]
		)
		XCTAssertEqual(php.array_udiff(["A", "B", "a"], ["a"], compareValues: compare), ["B"])
		XCTAssertEqual(php.array_uintersect(["A", "B", "a"], ["a"], compareValues: compare), ["A", "a"])
	}

	/// Checks nested merges, position replacement, and traversal with leaf keys.
	func test_array_recursive_operations() {
		let left: [AnyHashable: Any] = ["nested": ["one": 1], "collision": 1, 0: "left"]
		let right: [AnyHashable: Any] = ["nested": ["two": 2], "collision": 2, 0: "right"]

		let merged = php.array_merge_recursive(left, right)
		XCTAssertEqual(merged["nested"] as? [String: Int], ["one": 1, "two": 2])
		XCTAssertEqual(merged["collision"] as? [Int], [1, 2])
		XCTAssertEqual(merged[0] as? String, "left")
		XCTAssertEqual(merged[1] as? String, "right")

		var replaced = php.array_replace_recursive(left, right)
		XCTAssertEqual(replaced["collision"] as? Int, 2)
		XCTAssertEqual(replaced[0] as? String, "right")
		php.array_walk_recursive(&replaced) { value, key in
			if let number = value as? Int {
				value = "\(key):\(number)"
			}
		}
		XCTAssertEqual(replaced["collision"] as? String, "collision:2")
		XCTAssertEqual(replaced["nested"] as? [String: String], ["one": "one:1", "two": "two:2"])
	}

	/// Ensures cursor traversal retains keys and resets after the pointer leaves the array.
	func test_array_cursor_operations() {
		var cursor = PHPFramework.ArrayCursor(entries: [(key: "x", value: 1), (key: "y", value: 2)])
		XCTAssertEqual(php.pos(cursor), 1)
		XCTAssertEqual(php.key(cursor), "x")
		XCTAssertEqual(php.each(&cursor)?.key, "x")
		XCTAssertEqual(php.prev(&cursor), 1)
		XCTAssertEqual(php.end(&cursor), 2)
		XCTAssertNil(php.next(&cursor))
		XCTAssertNil(php.current(cursor))
		XCTAssertEqual(php.reset(&cursor), 1)
	}

	/// Verifies row alignment, tie-breaking, and comparator-controlled ordering.
	func test_array_sorting_operations() {
		let compare: (Int, Int) -> Int = { $0 - $1 }
		XCTAssertEqual(php.array_multisort([[2, 1, 1], [1, 2, 3]], descending: [1]), [[1, 1, 2], [3, 2, 1]])
		XCTAssertNil(php.array_multisort([[1], [2, 3]]))
		XCTAssertEqual(php.natsort(["item10", "item2", "item1"]), ["item1", "item2", "item10"])
		XCTAssertEqual(php.natcasesort(["A10", "a2", "a1"]), ["a1", "a2", "A10"])
		XCTAssertEqual(php.uasort(["a": 2, "b": 1], compare).map(\.key), ["b", "a"])
		XCTAssertEqual(php.uksort([2: "a", 1: "b"], compare).map(\.value), ["b", "a"])
		XCTAssertEqual(php.usort([2, 1], compare), [1, 2])
	}

	/// Verifies positional destructuring and imports into an explicit variable scope.
	func test_array_scope_operations() {
		var values = php.array("a", "b", "c")
		XCTAssertEqual(php.list(values, at: [2, 8, 0]), ["c", nil, "a"])
		php.array_walk(&values) { $0 += String($1) }
		XCTAssertEqual(values, ["a0", "b1", "c2"])

		var scope = ["a": 1]
		XCTAssertEqual(php.extract(["a": 2, "b": 3, "0": 4], into: &scope, overwrite: false), 1)
		XCTAssertEqual(php.compact(["a", "b", "c"], in: scope), ["a": 1, "b": 3])
	}

	/// Covers repeated keys and lengths that reach beyond the source array.
	func test_array_collision_and_negative_lengths() {
		XCTAssertEqual(php.array_combine(["a", "a"], [1, 2]), ["a": 2])
		XCTAssertEqual(php.array_fill_keys(["a", "a"], 1), ["a": 1])
		XCTAssertEqual(php.array_slice([0, 1, 2, 3], 1, -1), [1, 2])
		XCTAssertEqual(php.array_slice([0, 1, 2], 1, Int.max), [1, 2])
		XCTAssertEqual(php.array_splice([0, 1, 2, 3], 1, -1, [9]), [0, 9, 3])
	}
}
