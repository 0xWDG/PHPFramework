//
//  PHPFrameworkFileSystemImplementedTests.swift
//  PHPFramework
//
//  Created by Wesley de Groot on 28-06-26.
//  Copyright © 2016 WDGWV. All rights reserved.
//

import Foundation
@testable import PHPFramework
import XCTest

extension PHPFrameworkTests {
	func test_filesystem_helpers_read_write_and_remove_files() {
		let directory = URL(fileURLWithPath: NSTemporaryDirectory())
			.appendingPathComponent(UUID().uuidString, isDirectory: true)
		let file = directory.appendingPathComponent("sample.txt")

		XCTAssertTrue(php.mkdir(directory.path, recursive: true))
		XCTAssertTrue(php.file_exists(directory.path))
		XCTAssertTrue(php.is_dir(directory.path))

		XCTAssertTrue(php.file_put_contents(file.path, "alpha\nbeta\n"))
		XCTAssertTrue(php.file_exists(file.path))
		XCTAssertTrue(php.is_file(file.path))
		XCTAssertEqual(php.file_get_contents(file.path), "alpha\nbeta\n")
		XCTAssertEqual(php.file_lines(file.path), ["alpha", "beta"])
		XCTAssertEqual(php.basename(file.path), "sample.txt")
		XCTAssertEqual(php.dirname(file.path), directory.path)
		XCTAssertEqual(php.filesize(file.path), "11")

		XCTAssertTrue(php.unlink(file.path))
		XCTAssertFalse(php.file_exists(file.path))
		XCTAssertTrue(php.rmdir(directory.path))
	}
}

extension PHPFrameworkTests {
	func test_file_stream_binary_lifecycle() throws {
		let stream = try XCTUnwrap(php.tmpfile())
		XCTAssertTrue(php.set_file_buffer(stream, 0))
		let bytes = Data([0, 0xff, 0x7f, 0x0a])
		XCTAssertEqual(php.fwrite(stream, bytes), 4)
		XCTAssertEqual(php.ftell(stream), 4)
		XCTAssertTrue(php.fflush(stream))
		XCTAssertTrue(php.ftruncate(stream, 3))
		XCTAssertEqual(php.fstat(stream)?.size, 3)
		XCTAssertTrue(php.rewind(stream))
		XCTAssertEqual(php.fgetc(stream), 0)
		XCTAssertEqual(php.fread(stream, 8), Data([0xff, 0x7f]))
		XCTAssertTrue(php.feof(stream))
		XCTAssertTrue(php.fseek(stream, -1, .end))
		XCTAssertEqual(php.fgetc(stream), 0x7f)
		XCTAssertTrue(php.fclose(stream))
		XCTAssertNil(php.fread(stream, 1))
		XCTAssertFalse(php.fclose(stream))
	}

	func test_file_csv_parses_record_spanning_lines() throws {
		let stream = try XCTUnwrap(php.tmpfile())
		let fields = ["line\nbreak", "a,b", "quoted \"text\"", "trailing\\", "\r", ""]
		XCTAssertNotNil(php.fputcsv(stream, fields))
		XCTAssertTrue(php.rewind(stream))
		XCTAssertEqual(php.fgetcsv(stream), fields)
		XCTAssertNil(php.fgetcsv(stream))
	}

	func test_filesystem_path_operations_and_upload_provenance() throws {
		let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
		try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
		defer { try? FileManager.default.removeItem(at: root) }

		let source = root.appendingPathComponent("source.txt").path
		let copy = root.appendingPathComponent("copy.txt").path
		let link = root.appendingPathComponent("source-link").path
		let moved = root.appendingPathComponent("moved.txt").path
		XCTAssertTrue(php.file_put_contents(source, "alpha\r\n\r\nbeta\n"))
		XCTAssertEqual(php.file(source, keepingLineEndings: true), ["alpha\r\n", "\r\n", "beta\n"])
		XCTAssertEqual(php.file_lines(source), ["alpha", "", "beta"])
		XCTAssertTrue(php.copy(source, copy))
		XCTAssertEqual(php.file_get_contents(copy), php.file_get_contents(source))
		XCTAssertFalse(php.rmdir(root.path))
		XCTAssertFalse(php.unlink(root.path))
		XCTAssertTrue(php.symlink("source.txt", link))
		XCTAssertEqual(php.readlink(link), "source.txt")
		XCTAssertEqual(php.realpath(link), php.realpath(source))
		XCTAssertNotEqual(php.lstat(link)?.inode, php.stat(link)?.inode)
		XCTAssertTrue(php.is_file(link))
		XCTAssertTrue(php.is_link(link))
		XCTAssertEqual(php.basename(source, ".txt"), "source")
		XCTAssertEqual(php.dirname("relative.txt"), ".")
		XCTAssertEqual(php.pathinfo(source).pathExtension, "txt")
		XCTAssertEqual(php.glob(root.path + "/*.txt"), [copy, source])
		XCTAssertTrue(php.fnmatch("*.txt", "source.txt"))

		let request = PHPUploadContext(verifiedPOSTUploads: [source])
		let anotherRequest = PHPUploadContext(verifiedPOSTUploads: [])
		XCTAssertFalse(php.move_uploaded_file(source, moved, in: anotherRequest))
		XCTAssertFalse(php.is_uploaded_file(copy, in: request))
		XCTAssertTrue(php.is_uploaded_file(source, in: request))
		XCTAssertTrue(php.move_uploaded_file(source, moved, in: request))
		XCTAssertFalse(php.is_uploaded_file(source, in: request))
		XCTAssertTrue(php.is_link(link))
		XCTAssertFalse(php.is_file(link))
		XCTAssertTrue(php.is_file(moved))
	}

	func test_filesystem_scan_fields_and_parse_ini_sections() throws {
		let stream = try XCTUnwrap(php.tmpfile())
		XCTAssertNotNil(php.fputs(stream, "size=42, red\n"))
		XCTAssertTrue(php.rewind(stream))
		XCTAssertEqual(php.fscanf(stream, "size=%d, %s"), ["42", "red"])

		let ini = """
		debug = off
		[settings]
		path = "semi;colon"
		colors[] = blue
		colors[] = red
		"""
		XCTAssertEqual(php.parse_ini_string(ini, true), [
			"debug": .string(""),
			"settings": .section([
				"path": .string("semi;colon"),
				"colors": .array(["0": "blue", "1": "red"])
			])
		])
		XCTAssertNil(php.parse_ini_string("name = \"unfinished"))
	}

	#if os(macOS) || os(Linux)
	func test_process_stream_reports_exit_status() throws {
		let stream = try XCTUnwrap(php.popen("printf 'ready\\n'; exit 3", "r"))
		XCTAssertEqual(php.fgets(stream), "ready\n")
		XCTAssertEqual(php.pclose(stream), 3 << 8)
		XCTAssertNil(php.pclose(stream))
	}
	#endif
}
