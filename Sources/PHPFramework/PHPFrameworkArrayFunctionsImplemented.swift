//
// PHP Framework
// PHPFramework is a collection of the most common PHP functions, implemented in Swift.
//
// https://github.com/0xWDG/PHPFramework
//
// File:    PHPFrameworkArrayFunctionsImplemented.swift
// Created: 28-JUN-2026
// Creator: Wesley de Groot | @0xWDG
// Issue:   #4 (Array Functions)
// Prefix:  PFA

import Foundation

extension PHPFramework {
	/// Converts string keys to the requested case, resolving collisions in the input's iteration order.
	public func array_change_key_case<Value>(_ dict: [String: Value], uppercase: Bool = false) -> [String: Value] {
		return Dictionary(dict.map { key, value in
			(uppercase ? key.uppercased() : key.lowercased(), value)
		}, uniquingKeysWith: { _, latest in latest })
	}

	public func array_chunk<T>(_ arr: [T], _ size: Int, preserveKeys: Bool = false) -> [[T]] {
		guard size > 0 else {
			return []
		}

		return stride(from: 0, to: arr.count, by: size).map {
			Array(arr[$0..<Swift.min($0 + size, arr.count)])
		}
	}

	public func array_column<Value>(_ rows: [[String: Value]], _ column: String) -> [Value] {
		return rows.compactMap { $0[column] }
	}

	/// Pairs keys with values in order. Later occurrences of duplicate keys replace earlier assignments.
	public func array_combine<Key: Hashable, Value>(_ keys: [Key], _ values: [Value]) -> [Key: Value]? {
		guard keys.count == values.count else {
			return nil
		}

		return Dictionary(zip(keys, values), uniquingKeysWith: { _, latest in latest })
	}

	public func array_count_values<T: Hashable>(_ arr: [T]) -> [T: Int] {
		return arr.reduce(into: [:]) { counts, value in
			counts[value, default: 0] += 1
		}
	}

	public func array_diff<T: Hashable>(_ arr: [T], _ others: [T]...) -> [T] {
		let rejected = Set(others.flatMap { $0 })
		return arr.filter { !rejected.contains($0) }
	}

	public func array_diff_key<Key: Hashable, Value>(_ dict: [Key: Value], _ others: [Key: Any]...) -> [Key: Value] {
		let rejected = Set(others.flatMap { $0.keys })
		return dict.filter { !rejected.contains($0.key) }
	}

	public func array_fill<T>(_ startIndex: Int, _ count: Int, _ value: T) -> [Int: T] {
		guard count > 0 else {
			return [:]
		}

		return Dictionary(uniqueKeysWithValues: (startIndex..<(startIndex + count)).map { ($0, value) })
	}

	/// Assigns the same value to each distinct input key.
	public func array_fill_keys<Key: Hashable, Value>(_ keys: [Key], _ value: Value) -> [Key: Value] {
		return Dictionary(uniqueKeysWithValues: Set(keys).map { ($0, value) })
	}

	public func array_filter<T>(_ arr: [T], _ include: (T) -> Bool) -> [T] {
		return arr.filter(include)
	}

	/// Swaps keys and values, keeping the last key encountered for each duplicate value.
	public func array_flip<Key: Hashable, Value: Hashable>(_ dict: [Key: Value]) -> [Value: Key] {
		return Dictionary(dict.map { ($0.value, $0.key) }, uniquingKeysWith: { _, latest in latest })
	}

	public func array_intersect<T: Hashable>(_ arr: [T], _ others: [T]...) -> [T] {
		let accepted = others.map(Set.init)
		return arr.filter { value in accepted.allSatisfy { $0.contains(value) } }
	}

	public func array_intersect_key<Key: Hashable, Value>(_ dict: [Key: Value], _ others: [Key: Any]...) -> [Key: Value] {
		let accepted = others.map { Set($0.keys) }
		return dict.filter { entry in accepted.allSatisfy { $0.contains(entry.key) } }
	}

	public func array_key_exists<Key: Hashable, Value>(_ key: Key, _ dict: [Key: Value]) -> Bool {
		return dict.keys.contains(key)
	}

	public func key_exists<Key: Hashable, Value>(_ key: Key, _ dict: [Key: Value]) -> Bool {
		return array_key_exists(key, dict)
	}

	public func array_keys<Key, Value>(_ dict: [Key: Value]) -> [Key] {
		return Array(dict.keys)
	}

	public func array_map<T, U>(_ arr: [T], _ transform: (T) -> U) -> [U] {
		return arr.map(transform)
	}

	public func array_merge<T>(_ arrays: [T]...) -> [T] {
		return arrays.flatMap { $0 }
	}

	public func array_pad<T>(_ arr: [T], _ size: Int, _ value: T) -> [T] {
		let padding = abs(size) - arr.count
		guard padding > 0 else {
			return arr
		}

		let values = Array(repeating: value, count: padding)
		return size < 0 ? values + arr : arr + values
	}

	public func array_pop<T>(_ arr: [T]) -> T? {
		return arr.last
	}

	public func array_product<T: BinaryInteger>(_ arr: [T]) -> T {
		return arr.reduce(1, *)
	}

	public func array_push<T>(_ arr: [T], _ values: T...) -> [T] {
		return arr + values
	}

	public func array_rand<T>(_ arr: [T]) -> Int? {
		guard !arr.isEmpty else {
			return nil
		}

		return Int.random(in: arr.indices)
	}

	public func array_reduce<T, U>(_ arr: [T], _ initial: U, _ combine: (U, T) -> U) -> U {
		return arr.reduce(initial, combine)
	}

	public func array_replace<Key: Hashable, Value>(
		_ dict: [Key: Value],
		_ replacements: [Key: Value]...
	) -> [Key: Value] {
		return replacements.reduce(into: dict) { result, replacement in
			for (key, value) in replacement {
				result[key] = value
			}
		}
	}

	public func array_reverse<T>(_ arr: [T]) -> [T] {
		return Array(arr.reversed())
	}

	public func array_search<T: Equatable>(_ value: T, _ arr: [T]) -> Int? {
		return arr.firstIndex(of: value)
	}

	public func array_shift<T>(_ arr: [T]) -> T? {
		return arr.first
	}

	/// Copies the selected positions. Negative offsets and lengths are measured from the array's end.
	public func array_slice<T>(_ arr: [T], _ offset: Int, _ length: Int? = nil) -> [T] {
		let start = offset >= 0 ? offset : Swift.max(arr.count + offset, 0)
		guard start < arr.count else {
			return []
		}

		return Array(arr[start..<arraySliceEnd(count: arr.count, start: start, length: length)])
	}

	/// Returns a copy with the selected positions removed and the replacement inserted at the offset.
	/// Negative lengths leave that many elements at the end of the source.
	public func array_splice<T>(_ arr: [T], _ offset: Int, _ length: Int, _ replacement: [T] = []) -> [T] {
		let rawStart = offset >= 0 ? offset : Swift.max(arr.count + offset, 0)
		let start = Swift.min(rawStart, arr.count)
		let end = arraySliceEnd(count: arr.count, start: start, length: length)
		return Array(arr[..<start]) + replacement + Array(arr[end...])
	}

	/// Resolves an optional length to a valid end index without adding an unbounded offset.
	private func arraySliceEnd(count: Int, start: Int, length: Int?) -> Int {
		guard let length else { return count }
		return length < 0 ? Swift.max(count + length, start) : start + Swift.min(length, count - start)
	}

	public func array_sum<T: AdditiveArithmetic>(_ arr: [T]) -> T {
		return arr.reduce(.zero, +)
	}

	public func array_unique<T: Hashable>(_ arr: [T]) -> [T] {
		var seen = Set<T>()
		return arr.filter { seen.insert($0).inserted }
	}

	public func array_unshift<T>(_ arr: [T], _ values: T...) -> [T] {
		return values + arr
	}

	public func array_values<Key, Value>(_ dict: [Key: Value]) -> [Value] {
		return Array(dict.values)
	}

	public func arsort<T: Comparable>(_ arr: [T]) -> [T] {
		return arr.sorted(by: >)
	}

	/// Orders entries by descending value, returning the original keys with each sorted value.
	public func arsort<Key: Hashable, Value: Comparable>(_ dict: [Key: Value]) -> [(key: Key, value: Value)] {
		return dict.sorted { $0.value > $1.value }
	}

	public func asort<T: Comparable>(_ arr: [T]) -> [T] {
		return arr.sorted()
	}

	/// Orders entries by ascending value, returning the original keys with each sorted value.
	public func asort<Key: Hashable, Value: Comparable>(_ dict: [Key: Value]) -> [(key: Key, value: Value)] {
		return dict.sorted { $0.value < $1.value }
	}

	public func in_array<T: Equatable>(_ value: T, _ arr: [T]) -> Bool {
		return arr.contains(value)
	}

	public func krsort<Key: Comparable, Value>(_ dict: [Key: Value]) -> [(key: Key, value: Value)] {
		return dict.sorted { $0.key > $1.key }
	}

	public func ksort<Key: Comparable, Value>(_ dict: [Key: Value]) -> [(key: Key, value: Value)] {
		return dict.sorted { $0.key < $1.key }
	}

	public func range(_ start: Int, _ end: Int, _ step: Int = 1) -> [Int] {
		guard step != 0 else {
			return []
		}

		if start <= end {
			return Array(stride(from: start, through: end, by: abs(step)))
		}

		return Array(stride(from: start, through: end, by: -abs(step)))
	}

	public func reset<T>(_ arr: [T]) -> T? {
		return arr.first
	}

	public func rsort<T: Comparable>(_ arr: [T]) -> [T] {
		return arr.sorted(by: >)
	}

	public func shuffle<T>(_ arr: [T]) -> [T] {
		return arr.shuffled()
	}

	public func sort<T: Comparable>(_ arr: [T]) -> [T] {
		return arr.sorted()
	}
}

extension PHPFramework {
	/// Removes entries matching any comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	/// - Returns: The selected entries from the source.
	public func array_diff_assoc<Key: Hashable, Value: Equatable>(
		_ dict: [Key: Value],
		_ others: [Key: Value]...
	) -> [Key: Value] {
		return dict.filter { entry in
			!others.contains { other in
				guard let candidate = other[entry.key] else { return false }
				return entry.value == candidate
			}
		}
	}

	/// Removes entries matching any comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	///   - compareKeys: A comparator that returns zero for equivalent keys.
	/// - Returns: The selected entries from the source.
	public func array_diff_uassoc<Key: Hashable, Value: Equatable>(
		_ dict: [Key: Value],
		_ others: [Key: Value]...,
		compareKeys: (Key, Key) -> Int
	) -> [Key: Value] {
		return filterDictionaryDifference(dict, others) { first, second in
			compareKeys(first.key, second.key) == 0 && first.value == second.value
		}
	}

	/// Removes entries matching any comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	///   - compareKeys: A comparator that returns zero for equivalent keys.
	/// - Returns: The selected entries from the source.
	public func array_diff_ukey<Key: Hashable, Value>(
		_ dict: [Key: Value],
		_ others: [Key: Any]...,
		compareKeys: (Key, Key) -> Int
	) -> [Key: Value] {
		return filterDictionaryDifference(dict, others) { first, second in
			compareKeys(first.key, second.key) == 0
		}
	}

	/// Removes entries matching any comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	///   - compareValues: A comparator that returns zero for equivalent values.
	/// - Returns: The selected entries from the source.
	public func array_udiff_assoc<Key: Hashable, Value>(
		_ dict: [Key: Value],
		_ others: [Key: Value]...,
		compareValues: (Value, Value) -> Int
	) -> [Key: Value] {
		return dict.filter { entry in
			!others.contains { other in
				guard let candidate = other[entry.key] else { return false }
				return compareValues(entry.value, candidate) == 0
			}
		}
	}

	/// Removes entries matching any comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	///   - compareValues: A comparator that returns zero for equivalent values.
	///   - compareKeys: A comparator that returns zero for equivalent keys.
	/// - Returns: The selected entries from the source.
	public func array_udiff_uassoc<Key: Hashable, Value>(
		_ dict: [Key: Value],
		_ others: [Key: Value]...,
		compareValues: (Value, Value) -> Int,
		compareKeys: (Key, Key) -> Int
	) -> [Key: Value] {
		return filterDictionaryDifference(dict, others) { first, second in
			compareKeys(first.key, second.key) == 0 && compareValues(first.value, second.value) == 0
		}
	}

	/// Keeps entries matching every comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	/// - Returns: The selected entries from the source.
	public func array_intersect_assoc<Key: Hashable, Value: Equatable>(
		_ dict: [Key: Value],
		_ others: [Key: Value]...
	) -> [Key: Value] {
		return dict.filter { entry in
			others.allSatisfy { other in
				guard let candidate = other[entry.key] else { return false }
				return entry.value == candidate
			}
		}
	}

	/// Keeps entries matching every comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	///   - compareKeys: A comparator that returns zero for equivalent keys.
	/// - Returns: The selected entries from the source.
	public func array_intersect_uassoc<Key: Hashable, Value: Equatable>(
		_ dict: [Key: Value],
		_ others: [Key: Value]...,
		compareKeys: (Key, Key) -> Int
	) -> [Key: Value] {
		return filterDictionaryIntersection(dict, others) { first, second in
			compareKeys(first.key, second.key) == 0 && first.value == second.value
		}
	}

	/// Keeps entries matching every comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	///   - compareKeys: A comparator that returns zero for equivalent keys.
	/// - Returns: The selected entries from the source.
	public func array_intersect_ukey<Key: Hashable, Value>(
		_ dict: [Key: Value],
		_ others: [Key: Any]...,
		compareKeys: (Key, Key) -> Int
	) -> [Key: Value] {
		return filterDictionaryIntersection(dict, others) { first, second in
			compareKeys(first.key, second.key) == 0
		}
	}

	/// Keeps entries matching every comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	///   - compareValues: A comparator that returns zero for equivalent values.
	/// - Returns: The selected entries from the source.
	public func array_uintersect_assoc<Key: Hashable, Value>(
		_ dict: [Key: Value],
		_ others: [Key: Value]...,
		compareValues: (Value, Value) -> Int
	) -> [Key: Value] {
		return dict.filter { entry in
			others.allSatisfy { other in
				guard let candidate = other[entry.key] else { return false }
				return compareValues(entry.value, candidate) == 0
			}
		}
	}

	/// Keeps entries matching every comparison dictionary.
	/// The result retains the original keys and values.
	///
	/// - Parameters:
	///   - dict: The source dictionary.
	///   - others: The dictionaries to compare with the source.
	///   - compareValues: A comparator that returns zero for equivalent values.
	///   - compareKeys: A comparator that returns zero for equivalent keys.
	/// - Returns: The selected entries from the source.
	public func array_uintersect_uassoc<Key: Hashable, Value>(
		_ dict: [Key: Value],
		_ others: [Key: Value]...,
		compareValues: (Value, Value) -> Int,
		compareKeys: (Key, Key) -> Int
	) -> [Key: Value] {
		return filterDictionaryIntersection(dict, others) { first, second in
			compareKeys(first.key, second.key) == 0 && compareValues(first.value, second.value) == 0
		}
	}

	/// Excludes elements matching any comparison array.
	///
	/// - Parameters:
	///   - arr: The source array, whose element order is retained.
	///   - others: Arrays to compare with the source.
	///   - compareValues: A comparator that returns zero for equivalent values.
	/// - Returns: The matching selection from the source.
	public func array_udiff<Value>(
		_ arr: [Value],
		_ others: [Value]...,
		compareValues: (Value, Value) -> Int
	) -> [Value] {
		return arr.filter { value in
			!others.contains { other in
				other.contains { compareValues(value, $0) == 0 }
			}
		}
	}

	/// Retains elements matching every comparison array.
	///
	/// - Parameters:
	///   - arr: The source array, whose element order is retained.
	///   - others: Arrays to compare with the source.
	///   - compareValues: A comparator that returns zero for equivalent values.
	/// - Returns: The matching selection from the source.
	public func array_uintersect<Value>(
		_ arr: [Value],
		_ others: [Value]...,
		compareValues: (Value, Value) -> Int
	) -> [Value] {
		return arr.filter { value in
			others.allSatisfy { other in
				other.contains { compareValues(value, $0) == 0 }
			}
		}
	}

	/// Selects entries by applying the supplied predicate to pairs of dictionary entries.
	private func filterDictionaryDifference<Key: Hashable, Value, Other>(
		_ dict: [Key: Value],
		_ others: [[Key: Other]],
		matching: ((key: Key, value: Value), (key: Key, value: Other)) -> Bool
	) -> [Key: Value] {
		return dict.filter { entry in
			!others.contains { other in
				other.contains { matching(entry, $0) }
			}
		}
	}

	/// Selects entries by applying the supplied predicate to pairs of dictionary entries.
	private func filterDictionaryIntersection<Key: Hashable, Value, Other>(
		_ dict: [Key: Value],
		_ others: [[Key: Other]],
		matching: ((key: Key, value: Value), (key: Key, value: Other)) -> Bool
	) -> [Key: Value] {
		return dict.filter { entry in
			others.allSatisfy { other in
				other.contains { matching(entry, $0) }
			}
		}
	}

	/// Creates a Swift array from the supplied values in argument order.
	public func array<Value>(_ values: Value...) -> [Value] {
		return values
	}

	/// Copies the named entries out of an explicit variable scope.
	///
	/// - Parameters:
	///   - names: The variable names to look up. Missing names are skipped.
	///   - scope: The source variable bindings.
	/// - Returns: The requested bindings that exist in the source.
	public func compact<Value>(_ names: [String], in scope: [String: Value]) -> [String: Value] {
		let names = Set(names)
		return scope.filter { names.contains($0.key) }
	}

	/// Imports named entries into an explicit variable scope.
	///
	/// - Parameters:
	///   - values: The bindings to import. Entries that are invalid Swift identifiers are skipped.
	///   - scope: The variable bindings updated by the import.
	///   - overwrite: Whether existing bindings can be replaced.
	/// - Returns: The number of imported entries.
	@discardableResult
	public func extract<Value>(
		_ values: [String: Value],
		into scope: inout [String: Value],
		overwrite: Bool = true
	) -> Int {
		var imported = 0
		for (name, value) in values {
			guard let first = name.first, first.isLetter || first == "_",
				  name.dropFirst().allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" }),
				  overwrite || scope.index(forKey: name) == nil else {
				continue
			}
			scope[name] = value
			imported += 1
		}
		return imported
	}

	/// Reads positions for destructuring, maintaining the requested order and filling missing slots with nil.
	///
	/// - Parameters:
	///   - arr: The source array.
	///   - indices: Positions to extract.
	/// - Returns: A value or nil for each requested position.
	public func list<Value>(_ arr: [Value], at indices: [Int]) -> [Value?] {
		return indices.map { arr.indices.contains($0) ? arr[$0] : nil }
	}

	/// Visits each array element with its zero-based index and allows the callback to update the value in place.
	public func array_walk<Value>(_ arr: inout [Value], _ visit: (inout Value, Int) throws -> Void) rethrows {
		for index in arr.indices {
			try visit(&arr[index], index)
		}
	}

	/// Visits each dictionary value with its key and allows the callback to update the value in place.
	public func array_walk<Key: Hashable, Value>(
		_ dict: inout [Key: Value],
		_ visit: (inout Value, Key) throws -> Void
	) rethrows {
		for index in dict.keys {
			guard var value = dict[index] else { continue }
			try visit(&value, index)
			dict[index] = value
		}
	}

	/// Visits the leaves of a nested array, passing each leaf's index and allowing updates in place.
	public func array_walk_recursive(_ arr: inout [Any], _ visit: (inout Any, AnyHashable) -> Void) {
		for index in arr.indices {
			walkArrayLeaf(&arr[index], key: index, visit: visit)
		}
	}

	/// Visits the leaves of a nested dictionary, passing each leaf's key and allowing updates in place.
	public func array_walk_recursive(_ dict: inout [AnyHashable: Any], _ visit: (inout Any, AnyHashable) -> Void) {
		array_walk(&dict) { value, key in
			walkArrayLeaf(&value, key: key, visit: visit)
		}
	}

	/// Descends into nested containers or invokes the callback when a value has no children.
	private func walkArrayLeaf(_ value: inout Any, key: AnyHashable, visit: (inout Any, AnyHashable) -> Void) {
		if var children = value as? [Any] {
			array_walk_recursive(&children, visit)
			value = children
		} else if var children = value as? [AnyHashable: Any] {
			array_walk_recursive(&children, visit)
			value = children
		} else {
			visit(&value, key)
		}
	}

	/// Concatenates indexed arrays. Nested values in different slots retain their own positions.
	public func array_merge_recursive<Value>(_ arrays: [Value]...) -> [Value] {
		return arrays.flatMap { $0 }
	}

	/// Merges string keys recursively, collecting conflicting scalars and appending numeric entries.
	///
	/// - Parameter dictionaries: Input dictionaries in merge order.
	/// - Returns: The combined dictionary with numeric keys reassigned from zero.
	public func array_merge_recursive(_ dictionaries: [AnyHashable: Any]...) -> [AnyHashable: Any] {
		return mergeArrayDictionaries(dictionaries)
	}

	/// Accumulates keyed values, assigning a fresh zero-based offset to each numeric key.
	private func mergeArrayDictionaries(_ dictionaries: [[AnyHashable: Any]]) -> [AnyHashable: Any] {
		var result: [AnyHashable: Any] = [:]
		var offset = 0
		for dictionary in dictionaries {
			let indexed = dictionary.keys.compactMap { $0.base as? Int }.sorted()
			for index in indexed {
				result[offset] = dictionary[index]
				offset += 1
			}

			for (key, value) in dictionary where !(key.base is Int) {
				if let previous = result[key] {
					result[key] = mergeArrayValues(previous, value)
				} else {
					result[key] = value
				}
			}
		}
		return result
	}

	/// Merges two values that occupy the same string key in separate dictionaries.
	private func mergeArrayValues(_ first: Any, _ second: Any) -> Any {
		let left = first as? [Any] ?? [first]
		let right = second as? [Any] ?? [second]
		let firstDictionary = first as? [AnyHashable: Any]
		let secondDictionary = second as? [AnyHashable: Any]
		guard firstDictionary != nil || secondDictionary != nil else {
			return left + right
		}

		let firstEntries = firstDictionary ?? indexedArrayEntries(left)
		let secondEntries = secondDictionary ?? indexedArrayEntries(right)
		return mergeArrayDictionaries([firstEntries, secondEntries])
	}

	/// Maps indexed values to their numeric keys for operations that also accept named entries.
	private func indexedArrayEntries(_ values: [Any]) -> [AnyHashable: Any] {
		return Dictionary(uniqueKeysWithValues: values.enumerated().map { (AnyHashable($0.offset), $0.element) })
	}

	/// Replaces each existing key with the corresponding value in the next dictionary.
	///
	/// When both values are containers, their matching positions are replaced recursively.
	public func array_replace_recursive(_ dictionaries: [AnyHashable: Any]...) -> [AnyHashable: Any] {
		return dictionaries.reduce(into: [:]) { result, dictionary in
			result.merge(dictionary, uniquingKeysWith: replaceArrayValues)
		}
	}

	/// Applies each array's values to matching positions in the accumulated array.
	public func array_replace_recursive(_ arrays: [Any]...) -> [Any] {
		return arrays.reduce([], replaceArrayPositions)
	}

	/// Preserves positions absent from the incoming array and appends its new trailing values.
	private func replaceArrayPositions(_ current: [Any], _ incoming: [Any]) -> [Any] {
		var result = incoming
		for index in current.indices {
			if incoming.indices.contains(index) {
				result[index] = replaceArrayValues(current[index], incoming[index])
			} else {
				result.append(current[index])
			}
		}
		return result
	}

	/// Recursively combines values of the same container kind and replaces other values outright.
	private func replaceArrayValues(_ current: Any, _ incoming: Any) -> Any {
		let left = current as? [Any]
		let right = incoming as? [Any]
		if let left, let right {
			return replaceArrayPositions(left, right)
		}
		let leftEntries = (current as? [AnyHashable: Any]) ?? left.map(indexedArrayEntries)
		let rightEntries = (incoming as? [AnyHashable: Any]) ?? right.map(indexedArrayEntries)
		if let leftEntries, let rightEntries {
			return array_replace_recursive(leftEntries, rightEntries)
		}
		return incoming
	}

	/// Sorts rows together, using each column in order to break ties in earlier columns.
	///
	/// - Parameters:
	///   - columns: Columns of equal length whose positions must stay aligned.
	///   - descending: Indices of columns to sort in descending order.
	/// - Returns: The reordered columns, or nil if column lengths differ.
	public func array_multisort<Value: Comparable>(_ columns: [[Value]], descending: Set<Int> = []) -> [[Value]]? {
		let count = columns.first?.count ?? 0
		guard columns.allSatisfy({ $0.count == count }) else { return nil }

		let positions = (0..<count).sorted { left, right in
			for (index, column) in columns.enumerated() where column[left] != column[right] {
				return descending.contains(index) ? column[left] > column[right] : column[left] < column[right]
			}
			return false
		}
		return columns.map { column in positions.map { column[$0] } }
	}

	/// Sorts strings with digit runs ordered numerically, preserving the original order of ties.
	public func natsort(_ arr: [String]) -> [String] {
		return arr.sorted { $0.compare($1, options: .numeric) == .orderedAscending }
	}

	/// Sorts dictionary entries naturally by value and retains the original keys.
	public func natsort<Key: Hashable>(_ dict: [Key: String]) -> [(key: Key, value: String)] {
		return dict.sorted { $0.value.compare($1.value, options: .numeric) == .orderedAscending }
	}

	/// Sorts strings naturally while ignoring case and preserving the original order of ties.
	public func natcasesort(_ arr: [String]) -> [String] {
		return arr.sorted { $0.compare($1, options: [.numeric, .caseInsensitive]) == .orderedAscending }
	}

	/// Sorts dictionary entries naturally by value with case ignored and retains the original keys.
	public func natcasesort<Key: Hashable>(_ dict: [Key: String]) -> [(key: Key, value: String)] {
		return dict.sorted { $0.value.compare($1.value, options: [.numeric, .caseInsensitive]) == .orderedAscending }
	}

	/// Orders entries by value while retaining their keys in the sorted result.
	public func uasort<Key: Hashable, Value>(
		_ dict: [Key: Value],
		_ compareValues: (Value, Value) -> Int
	) -> [(key: Key, value: Value)] {
		return dict.sorted { compareValues($0.value, $1.value) < 0 }
	}

	/// Orders entries by key while retaining their values in the sorted result.
	public func uksort<Key: Hashable, Value>(
		_ dict: [Key: Value],
		_ compareKeys: (Key, Key) -> Int
	) -> [(key: Key, value: Value)] {
		return dict.sorted { compareKeys($0.key, $1.key) < 0 }
	}

	/// Orders values with a comparator that returns a negative number when the first value should sort before the second.
	public func usort<Value>(_ arr: [Value], _ compareValues: (Value, Value) -> Int) -> [Value] {
		return arr.sorted { compareValues($0, $1) < 0 }
	}
}

extension PHPFramework {
	/// The ordered entries and current position used by the PHP-style pointer operations.
	///
	/// Store this value alongside the array you want to traverse. Copying a cursor also
	/// copies its position, so multiple traversals can advance independently.
	public struct ArrayCursor<Key, Value> {
		/// The entries in iteration order.
		fileprivate let entries: [(key: Key, value: Value)]

		/// The active index, or nil after advancing beyond either end of the entries.
		fileprivate var position: Int?

		/// Starts the cursor at the first given entry.
		///
		/// - Parameter entries: Source entries in the order they should be visited.
		public init(entries: [(key: Key, value: Value)]) {
			self.entries = entries
			self.position = entries.indices.first
		}

		/// Creates a zero-based cursor over an indexed array.
		public init(_ values: [Value]) where Key == Int {
			self.init(entries: values.enumerated().map { (key: $0.offset, value: $0.element) })
		}

		/// The entry at the current position, if that position is valid.
		fileprivate var entry: (key: Key, value: Value)? {
			return position.map { entries[$0] }
		}

		/// Advances or rewinds a valid pointer. A cursor past either end must be reset to reenter the array.
		fileprivate mutating func move(by distance: Int) -> Value? {
			guard let position else { return nil }

			let target = position + distance
			self.position = entries.indices.contains(target) ? target : nil
			return entry?.value
		}
	}

	/// Reads the cursor's current value without advancing its position.
	public func current<Key, Value>(_ cursor: ArrayCursor<Key, Value>) -> Value? {
		return cursor.entry?.value
	}

	/// Reads the cursor's current value, following PHP's alias for ``current(_:)``.
	public func pos<Key, Value>(_ cursor: ArrayCursor<Key, Value>) -> Value? {
		return current(cursor)
	}

	/// Reads the key at the cursor's current position.
	public func key<Key, Value>(_ cursor: ArrayCursor<Key, Value>) -> Key? {
		return cursor.entry?.key
	}

	/// Returns the current pair and advances the cursor to the next position.
	public func each<Key, Value>(_ cursor: inout ArrayCursor<Key, Value>) -> (key: Key, value: Value)? {
		let entry = cursor.entry
		_ = cursor.move(by: 1)
		return entry
	}

	/// Advances the cursor by one entry and returns the new current value.
	public func next<Key, Value>(_ cursor: inout ArrayCursor<Key, Value>) -> Value? {
		return cursor.move(by: 1)
	}

	/// Rewinds the cursor by one entry and returns the new current value.
	public func prev<Key, Value>(_ cursor: inout ArrayCursor<Key, Value>) -> Value? {
		return cursor.move(by: -1)
	}

	/// Moves the cursor to the first entry and returns its value.
	public func reset<Key, Value>(_ cursor: inout ArrayCursor<Key, Value>) -> Value? {
		cursor.position = cursor.entries.indices.first
		return current(cursor)
	}

	/// Moves the cursor to the last entry and returns its value.
	public func end<Key, Value>(_ cursor: inout ArrayCursor<Key, Value>) -> Value? {
		cursor.position = cursor.entries.indices.last
		return current(cursor)
	}
}
