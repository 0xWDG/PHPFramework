//
// PHP Framework
// PHPFramework is a collection of the most common PHP functions, implemented in Swift.
//
// https://github.com/0xWDG/PHPFramework
//
// File:    PHPFrameworkArrayFunctions.swift
// Created: 21-JAN-2016
// Creator: Wesley de Groot | @0xWDG
// Issue:   #4 (Array Functions)
// Prefix:  PFA

import Foundation

/// PHPFramework
///
/// A Swift framework inspired by some PHP Functions.
extension PHPFramework {
	/// Count all elements in an array, or something in an object
	///
	/// - Parameter arr: The Array<Any>
	///
	/// - Returns: Integer of array count
	public func count(_ arr: [Any]) -> Int {
		return arr.count
	}

	/// Count all elements in an array, or something in an object
	///
	/// - Parameter dict: Dictionary<String, Any>
	///
	/// - Returns: Integer of Dictionary count
	public func count(_ dict: [String: Any]) -> Int {
		return dict.count
	}

	/// Reads the last element of an array without constructing a traversal cursor.
	///
	/// Use the cursor overload to update the position for later traversal.
	/// - Parameter arr: The array to inspect.
	/// - Returns: The last element, or `false` when the array is empty.
	public func end(_ arr: [Any]) -> Any {
		return arr.last ?? false
	}

	/// Set the internal pointer of an Dictionary to its last element
	///
	/// - Parameter dict: Dictionary<String, Any>
	///
	/// - Returns: the element on the last position
	public func end(_ dict: [String: Any]) -> Any {
        return Array(dict.values).last ?? Bool(false) as Any
	}

	/// Alias of ``count(_:)``
	///
	/// - Parameter arr: The Array<Any>
	///
	/// - Returns: Integer of array count
	public func sizeof(_ arr: [Any]) -> Int {
		return count(arr)
	}

	/// Alias of ``count(_:)``
	///
	/// - Parameter dict: Dictionary<String, Any>
	///
	/// - Returns: Integer of Dictionary count
	public func sizeof(_ dict: [String: Any]) -> Int {
		return count(dict)
	}

}
