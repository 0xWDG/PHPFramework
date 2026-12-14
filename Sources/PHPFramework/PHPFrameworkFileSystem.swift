//
// PHP Framework
// PHPFramework is a collection of the most common PHP functions, implemented in Swift.
//
// https://github.com/0xWDG/PHPFramework
//
// File:    PHPFrameworkFileSystem.swift
// Created: 21-JAN-2016
// Creator: Wesley de Groot | @0xWDG
// Issue:   #8 (File System Functions)
// Prefix:  PFFS

import Foundation

#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

/// PHPFramework
///
/// A Swift framework inspired by some PHP Functions.
extension PHPFramework {

	/// Returns the final path component, optionally removing a matching suffix.
	public func basename(_ path: String, _ suffix: String = "") -> String {
		let name = path.split(separator: "/").last.map(String.init) ?? ""
		return !suffix.isEmpty && name != suffix && name.hasSuffix(suffix)
			? String(name.dropLast(suffix.count)) : name
	}

	/// Changes the target’s group ID, returning whether the operating system accepted the change.
	public func chgrp(_ path: String, _ group: gid_t) -> Bool {
		return !path.contains("\0") && FilesystemPOSIX.chown(path, uid_t.max, group) == 0
	}

	/// Changes the target’s POSIX permission bits, returning whether the system accepted the change.
	public func chmod(_ path: String, _ mode: mode_t) -> Bool {
		return !path.contains("\0") && FilesystemPOSIX.chmod(path, mode) == 0
	}

	/// Changes the target’s owning user ID, returning whether the system accepted the change.
	public func chown(_ path: String, _ owner: uid_t) -> Bool {
		return !path.contains("\0") && FilesystemPOSIX.chown(path, owner, gid_t.max) == 0
	}

	/// Completes immediately because metadata and canonical paths are read directly from the OS.
	public func clearstatcache(_ path: String? = nil) -> Bool {
		return true
	}

	/// Copies a file, replacing the contents of an existing destination file.
	public func copy(_ source: String, _ destination: String) -> Bool {
		guard is_file(source), let input = fopen(source),
			  let temporary = tempnam(dirname(destination), ".php-copy-") else { return false }
		defer { _ = unlink(temporary) }
		guard let output = fopen(temporary, "w") else { return false }
		while let bytes = fread(input, 64 * 1024) {
			if bytes.isEmpty {
				return fclose(output) && rename(temporary, destination)
			}
			guard fwrite(output, bytes) == bytes.count else { return false }
		}
		return false
	}

	/// Removes a file or symbolic link.
	public func delete(_ path: String) -> Bool {
		return unlink(path)
	}

	/// Removes trailing path components without accessing the filesystem.
	public func dirname(_ path: String, _ levels: Int = 1) -> String {
		guard levels > 0 else { return path }
		var result = path[...]
		for _ in 0..<levels {
			while result.last == "/" { result.removeLast() }
			guard let separator = result.lastIndex(of: "/") else {
				return result.isEmpty && path.hasPrefix("/") ? "/" : "."
			}
			result = result[..<separator]
			while result.last == "/" { result.removeLast() }
			if result.isEmpty { return "/" }
		}
		return String(result)
	}

	/// Returns available space on filesystem or disk partition
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func disk_free_space(_ fh: String? = "") -> Int64? {
		let attrs = try? FileManager.default.attributesOfFileSystem(forPath: filesystemPath(fh))
		return (attrs?[.systemFreeSize] as? NSNumber)?.int64Value
	}

	/// Returns the total size of a filesystem or disk partition
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func disk_total_space(_ fh: String? = "") -> Int64? {
		let attrs = try? FileManager.default.attributesOfFileSystem(forPath: filesystemPath(fh))
		return (attrs?[.systemSize] as? NSNumber)?.int64Value
	}

	/// Alias of ``disk_free_space(_:)``
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func diskfreespace(_ fh: String? = "") -> Int64? {
		return disk_free_space(fh)
	}

	/// Checks whether a file or directory exists
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func file_exists(_ fh: String) -> Bool {
		return FileManager.default.fileExists(atPath: fh)
	}

	/// Reads entire file into a string
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func file_get_contents(_ fh: String) -> String {
		return (try? String(contentsOfFile: fh, encoding: .utf8)) ?? ""
	}

	/// Write a string to a file
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func file_put_contents(_ fh: String) -> Bool {
		return file_put_contents(fh, "")
	}

	/// Write a string to a file.
	public func file_put_contents(_ fh: String, _ contents: String) -> Bool {
		do {
			try contents.write(toFile: fh, atomically: true, encoding: .utf8)
			return true
		} catch {
			return false
		}
	}

	/// Reads a UTF-8 file as one string using the original path-based API.
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func file(_ fh: String) -> String {
		return file_get_contents(fh)
	}

	/// Reads a UTF-8 file into lines, preserving their terminators when requested.
	/// - Returns: An empty array for an empty file, or nil if any line cannot be read as UTF-8.
	public func file(_ path: String, keepingLineEndings: Bool) -> [String]? {
		guard is_file(path), let contents = try? String(contentsOfFile: path, encoding: .utf8) else { return nil }
		let bytes = contents.utf8
		var lines: [String] = []
		var start = bytes.startIndex
		for end in bytes.indices where bytes[end] == 10 {
			var upperBound = keepingLineEndings ? bytes.index(after: end) : end
			if !keepingLineEndings, end > start, bytes[bytes.index(before: end)] == 13 {
				upperBound = bytes.index(before: end)
			}
			if let line = String(bytes: bytes[start..<upperBound], encoding: .utf8) { lines.append(line) }
			start = bytes.index(after: end)
		}
		if start < bytes.endIndex, let tail = String(bytes: bytes[start...], encoding: .utf8) {
			lines.append(tail)
		}
		return lines
	}

	/// Reads entire file into an array of lines.
	public func file_lines(_ fh: String) -> [String] {
		return file(fh, keepingLineEndings: false) ?? []
	}

	/// Returns the file’s accessTime as a decimal string, or an empty string on failure.
	public func fileatime(_ path: String) -> String {
		return stat(path).map { String($0.accessTime) } ?? ""
	}

	/// Returns the file’s changeTime as a decimal string, or an empty string on failure.
	public func filectime(_ path: String) -> String {
		return stat(path).map { String($0.changeTime) } ?? ""
	}

	/// Returns the file’s groupID as a decimal string, or an empty string on failure.
	public func filegroup(_ path: String) -> String {
		return stat(path).map { String($0.groupID) } ?? ""
	}

	/// Returns the file’s inode as a decimal string, or an empty string on failure.
	public func fileinode(_ path: String) -> String {
		return stat(path).map { String($0.inode) } ?? ""
	}

	/// Returns the file’s modificationTime as a decimal string, or an empty string on failure.
	public func filemtime(_ path: String) -> String {
		return stat(path).map { String($0.modificationTime) } ?? ""
	}

	/// Returns the file’s ownerID as a decimal string, or an empty string on failure.
	public func fileowner(_ path: String) -> String {
		return stat(path).map { String($0.ownerID) } ?? ""
	}

	/// Returns the file’s mode as a decimal string, or an empty string on failure.
	public func fileperms(_ path: String) -> String {
		return stat(path).map { String($0.mode) } ?? ""
	}

	/// Returns the file’s size as a decimal string, or an empty string on failure.
	public func filesize(_ path: String) -> String {
		return stat(path).map { String($0.size) } ?? ""
	}

	/// Returns the pathname’s file type, including symbolic links and special files.
	public func filetype(_ path: String) -> String {
		guard let info = lstat(path) else { return "unknown" }
		switch info.mode & S_IFMT {
		case S_IFREG: return "file"
		case S_IFDIR: return "dir"
		case S_IFLNK: return "link"
		case S_IFBLK: return "block"
		case S_IFCHR: return "char"
		case S_IFIFO: return "fifo"
		case S_IFSOCK: return "socket"
		default: return "unknown"
		}
	}

	/// Matches a pathname against a shell-style pattern using POSIX matching flags.
	public func fnmatch(_ pattern: String, _ path: String, _ flags: Int32 = 0) -> Bool {
		return FilesystemPOSIX.fnmatch(pattern, path, flags) == 0
	}

	/// Alias of ``fwrite(_:)``
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func fputs(_ fh: String) -> Bool {
		return fwrite(fh)
	}

	/// Binary-safe file read
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func fread(_ fh: String) -> String {
		return file_get_contents(fh)
	}

	/// Binary-safe file write
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func fwrite(_ fh: String) -> Bool {
		return file_put_contents(fh, "")
	}

	/// Binary-safe file write.
	public func fwrite(_ fh: String, _ contents: String) -> Bool {
		return file_put_contents(fh, contents)
	}

	/// Expands a glob pattern. No matches yields an empty array, and a system error yields nil.
	public func glob(_ pattern: String, _ flags: Int32 = 0) -> [String]? {
		guard !pattern.contains("\0"), (flags & (GLOB_APPEND | GLOB_DOOFFS)) == 0 else { return nil }
		var matches = glob_t()
		defer { globfree(&matches) }
		let status = FilesystemPOSIX.glob(pattern, flags, nil, &matches)
		if status == GLOB_NOMATCH { return [] }
		guard status == 0, let paths = matches.gl_pathv else { return nil }
		return (0..<Int(matches.gl_pathc)).compactMap { index in
			paths[index].map { String(cString: $0) }
		}
	}

	/// Tells whether the filename is a directory
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func is_dir(_ fh: String) -> Bool {
		var isDirectory = ObjCBool(false)
		return FileManager.default.fileExists(atPath: fh, isDirectory: &isDirectory) && isDirectory.boolValue
	}

	/// Tells whether the filename is executable
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func is_executable(_ fh: String) -> Bool {
		return FileManager.default.isExecutableFile(atPath: fh)
	}

	/// Tests whether the pathname resolves to a regular file.
	public func is_file(_ path: String) -> Bool {
		guard let info = stat(path) else { return false }
		return (info.mode & S_IFMT) == S_IFREG
	}

	/// Tests whether a directory entry is a symbolic link, including a broken link.
	public func is_link(_ path: String) -> Bool {
		return filetype(path) == "link"
	}

	/// Tells whether a file exists and is readable
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func is_readable(_ fh: String) -> Bool {
		return FileManager.default.isReadableFile(atPath: fh)
	}

	/// Tells whether the filename is writable
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func is_writeable(_ fh: String) -> Bool {
		return is_writable(fh)
	}

	/// is_writable
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func is_writable(_ fh: String) -> Bool {
		return FileManager.default.isWritableFile(atPath: fh)
	}

	/// Alias of ``is_writable(_:)``
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func iswriteable(_ fh: String) -> Bool {
		return is_writable(fh)
	}

	/// Updates permissions or ownership on the link itself, returning whether the system accepted the change.
	public func lchgrp(_ path: String, _ group: gid_t) -> Bool {
		return !path.contains("\0") && FilesystemPOSIX.lchown(path, uid_t.max, group) == 0
	}

	/// Updates permissions or ownership on the link itself, returning whether the system accepted the change.
	public func lchown(_ path: String, _ owner: uid_t) -> Bool {
		return !path.contains("\0") && FilesystemPOSIX.lchown(path, owner, gid_t.max) == 0
	}

	/// Creates a hard link to an existing file.
	public func link(_ source: String, _ destination: String) -> Bool {
		return !source.contains("\0") && !destination.contains("\0") && FilesystemPOSIX.link(source, destination) == 0
	}

	/// Returns the device ID of the directory entry, or an empty string on failure.
	public func linkinfo(_ path: String) -> String {
		return lstat(path).map { String($0.device) } ?? ""
	}

	/// Reads filesystem metadata, returning nil if the entry cannot be accessed.
	public func lstat(_ path: String) -> PHPFileStatus? {
		guard !path.contains("\0") else { return nil }
		var info = FilesystemStat()
		return fstatat(AT_FDCWD, path, &info, AT_SYMLINK_NOFOLLOW) == 0 ? PHPFileStatus(info) : nil
	}

	/// Makes directory
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func mkdir(_ fh: String) -> Bool {
		return mkdir(fh, recursive: false)
	}

	/// Makes directory.
	public func mkdir(_ fh: String, recursive: Bool) -> Bool {
		do {
			try FileManager.default.createDirectory(
				atPath: fh,
				withIntermediateDirectories: recursive,
				attributes: nil
			)
			return true
		} catch {
			return false
		}
	}

	/// Creates one directory with the requested POSIX mode, subject to the process creation mask.
	public func mkdir(_ path: String, _ mode: mode_t) -> Bool {
		return !path.contains("\0") && FilesystemPOSIX.mkdir(path, mode) == 0
	}

	/// Outputs a file
	///
	/// - Parameter fh: String
	///
	/// - Returns: Any
	public func readfile(_ fh: String) -> String {
		return file_get_contents(fh)
	}

	/// Streams a local file into an output handle.
	/// - Returns: The number of bytes written, or nil if reading or writing fails.
	public func readfile(_ path: String, to output: FileHandle) -> Int? {
		guard is_file(path), let stream = fopen(path) else { return nil }
		return writeRemaining(stream, to: output)
	}

	/// Returns the literal target of a symbolic link, or nil when the link cannot be read.
	public func readlink(_ path: String) -> String? {
		return try? FileManager.default.destinationOfSymbolicLink(atPath: path)
	}

	/// Returns the canonical-path cache entries. Paths are resolved directly, so the cache is empty.
	public func realpath_cache_get() -> [String: String] {
		return [:]
	}

	/// Returns the canonical-path cache size in bytes. Direct path resolution does not allocate a cache.
	public func realpath_cache_size() -> Int {
		return 0
	}

	/// Resolves an existing path and its symbolic links, or returns an empty string on failure.
	public func realpath(_ path: String) -> String {
		guard !path.contains("\0"), let resolved = FilesystemPOSIX.realpath(path.isEmpty ? "." : path, nil) else { return "" }
		defer { free(resolved) }
		return String(cString: resolved)
	}

	/// Renames a directory entry.
	public func rename(_ source: String, _ destination: String) -> Bool {
		return !source.contains("\0") && !destination.contains("\0") && FilesystemPOSIX.rename(source, destination) == 0
	}

	/// Removes an empty directory.
	public func rmdir(_ path: String) -> Bool {
		return !path.contains("\0") && FilesystemPOSIX.rmdir(path) == 0
	}

	/// Reads filesystem metadata, returning nil if the entry cannot be accessed.
	public func stat(_ path: String) -> PHPFileStatus? {
		guard !path.contains("\0") else { return nil }
		var info = FilesystemStat()
		return fstatat(AT_FDCWD, path, &info, 0) == 0 ? PHPFileStatus(info) : nil
	}

	/// Creates a symbolic link. Relative targets are resolved from the link’s directory.
	public func symlink(_ target: String? = nil, _ path: String? = nil) -> Bool {
		guard let target, let path, !target.contains("\0"), !path.contains("\0") else { return false }
		return FilesystemPOSIX.symlink(target, path) == 0
	}

	/// Atomically creates an owner-only temporary file and returns its path.
	public func tempnam(_ directory: String, _ prefix: String) -> String? {
		let name = String(prefix.prefix(63))
		guard !directory.contains("\0"), !name.contains("/"), !name.contains("\0") else { return nil }
		let template = (directory as NSString).appendingPathComponent(name + "XXXXXX")
		var pathname = template.utf8CString
		let descriptor = pathname.withUnsafeMutableBufferPointer { buffer in
			buffer.baseAddress.map { mkstemp($0) } ?? -1
		}
		guard descriptor >= 0 else { return nil }
		_ = close(descriptor)
		return pathname.withUnsafeBufferPointer { $0.baseAddress.map { String(cString: $0) } }
	}

	/// Creates the file if necessary and updates access and modification times without truncating contents.
	public func touch(_ path: String, _ modificationTime: Date = Date(), _ accessTime: Date? = nil) -> Bool {
		guard !path.contains("\0"), let atime = filesystemTimestamp(accessTime ?? modificationTime),
			  let mtime = filesystemTimestamp(modificationTime) else { return false }
		let descriptor = open(path, O_WRONLY | O_CREAT | O_EXCL, 0o666)
		if descriptor >= 0 {
			_ = close(descriptor)
		} else if errno != EEXIST {
			return false
		}
		var timestamps = [atime, mtime]
		return utimes(path, &timestamps) == 0
	}

	/// Sets the process-wide file creation mask and returns its previous value.
	public func umask(_ mask: mode_t) -> mode_t {
		return FilesystemPOSIX.umask(mask)
	}

	/// Removes a file or symbolic link.
	public func unlink(_ path: String) -> Bool {
		return !path.contains("\0") && FilesystemPOSIX.unlink(path) == 0
	}

	/// Resolves the optional disk-statistics path to the working directory when omitted.
	private func filesystemPath(_ fh: String?) -> String {
		if let fh, !fh.isEmpty {
			return fh
		}

		return FileManager.default.currentDirectoryPath
	}

}

/// Provides native functions whose names overlap methods on the framework.
private enum FilesystemPOSIX {
	#if canImport(Darwin)
	static let chmod = Darwin.chmod
	static let chown = Darwin.chown
	static let lchown = Darwin.lchown
	static let link = Darwin.link
	static let rename = Darwin.rename
	static let unlink = Darwin.unlink
	static let rmdir = Darwin.rmdir
	static let mkdir = Darwin.mkdir
	static let symlink = Darwin.symlink
	static let fnmatch = Darwin.fnmatch
	static let glob = Darwin.glob
	static let realpath = Darwin.realpath
	static let umask = Darwin.umask
	static let fopen = Darwin.fopen
	static let fclose = Darwin.fclose
	static let feof = Darwin.feof
	static let fflush = Darwin.fflush
	static let fgetc = Darwin.fgetc
	static let fstat = Darwin.fstat
	static let ftruncate = Darwin.ftruncate
	static let fwrite = Darwin.fwrite
	static let write = Darwin.write
	static let fread = Darwin.fread
	static let tmpfile = Darwin.tmpfile
	static let setvbuf = Darwin.setvbuf
	#else
	static let chmod = Glibc.chmod
	static let chown = Glibc.chown
	static let lchown = Glibc.lchown
	static let link = Glibc.link
	static let rename = Glibc.rename
	static let unlink = Glibc.unlink
	static let rmdir = Glibc.rmdir
	static let mkdir = Glibc.mkdir
	static let symlink = Glibc.symlink
	static let fnmatch = Glibc.fnmatch
	static let glob = Glibc.glob
	static let realpath = Glibc.realpath
	static let umask = Glibc.umask
	static let fopen = Glibc.fopen
	static let fclose = Glibc.fclose
	static let feof = Glibc.feof
	static let fflush = Glibc.fflush
	static let fgetc = Glibc.fgetc
	static let fstat = Glibc.fstat
	static let ftruncate = Glibc.ftruncate
	static let fwrite = Glibc.fwrite
	static let write = Glibc.write
	static let fread = Glibc.fread
	static let tmpfile = Glibc.tmpfile
	static let setvbuf = Glibc.setvbuf
	#endif

	/// Applies a BSD file lock using the imported C function.
	static func lock(_ descriptor: Int32, _ operation: Int32) -> Int32 {
		return flock(descriptor, operation)
	}
}

private typealias FilesystemStat = stat

/// A snapshot of numeric file metadata returned by the operating system.
public struct PHPFileStatus {
	/// The device holding the filesystem.
	public let device: Int64
	/// The inode number on the filesystem.
	public let inode: UInt64
	/// The permission bits and file type in the POSIX mode.
	public let mode: mode_t
	/// The number of directory entries referencing the inode.
	public let linkCount: UInt64
	/// The owning user’s numeric ID.
	public let ownerID: uid_t
	/// The owning group’s numeric ID.
	public let groupID: gid_t
	/// The device represented by a special file.
	public let specialDevice: Int64
	/// The size of the file in bytes.
	public let size: Int64
	/// The time of the last access in seconds since the Unix epoch.
	public let accessTime: Int64
	/// The time of the last content modification in seconds since the Unix epoch.
	public let modificationTime: Int64
	/// The time of the last inode change in seconds since the Unix epoch.
	public let changeTime: Int64
	/// The filesystem’s preferred I/O block size.
	public let blockSize: Int64
	/// The number of blocks allocated to the file.
	public let blockCount: Int64

	/// Copies the native metadata into a portable Swift representation.
	fileprivate init(_ info: FilesystemStat) {
		device = Int64(info.st_dev)
		inode = UInt64(info.st_ino)
		mode = info.st_mode
		linkCount = UInt64(info.st_nlink)
		ownerID = info.st_uid
		groupID = info.st_gid
		specialDevice = Int64(info.st_rdev)
		size = Int64(info.st_size)
		#if canImport(Darwin)
		accessTime = Int64(info.st_atimespec.tv_sec)
		modificationTime = Int64(info.st_mtimespec.tv_sec)
		changeTime = Int64(info.st_ctimespec.tv_sec)
		#else
		accessTime = Int64(info.st_atim.tv_sec)
		modificationTime = Int64(info.st_mtim.tv_sec)
		changeTime = Int64(info.st_ctim.tv_sec)
		#endif
		blockSize = Int64(info.st_blksize)
		blockCount = Int64(info.st_blocks)
	}
}

/// Converts a date into POSIX seconds and microseconds without trapping on out-of-range values.
private func filesystemTimestamp(_ date: Date) -> timeval? {
	let interval = date.timeIntervalSince1970
	let seconds = floor(interval)
	guard let whole = Int(exactly: seconds) else { return nil }
	return timeval(tv_sec: whole, tv_usec: suseconds_t((interval - seconds) * 1_000_000))
}

/// Owns a native file or process stream and serializes access with a lock.
public final class PHPFileStream {
	private let lock = NSLock()
	private var pointer: UnsafeMutablePointer<FILE>?
	private let waitForProcess: (() -> Int32)?

	/// Takes ownership of a native stream, which must be closed with the matching C API.
	fileprivate init(_ pointer: UnsafeMutablePointer<FILE>, waitForProcess: (() -> Int32)? = nil) {
		self.pointer = pointer
		self.waitForProcess = waitForProcess
	}

	deinit {
		_ = close()
	}

	/// Runs a synchronous operation while the native stream is open.
	fileprivate func use<Result>(_ operation: (UnsafeMutablePointer<FILE>) -> Result?) -> Result? {
		lock.lock()
		defer { lock.unlock() }
		guard let pointer else { return nil }
		return operation(pointer)
	}

	/// Closes the native stream exactly once. Process streams return the native wait status.
	fileprivate func close(requireProcess: Bool = false) -> Int32? {
		lock.lock()
		defer { lock.unlock() }
		guard let pointer, !requireProcess || waitForProcess != nil else { return nil }
		self.pointer = nil
		let closeStatus = FilesystemPOSIX.fclose(pointer)
		let processStatus = waitForProcess?()
		return closeStatus == 0 ? (processStatus ?? closeStatus) : closeStatus
	}
}

/// Describes the three stream-relative seek positions.
public enum PHPFileSeekOrigin: Int32 {
	/// Counts from the beginning of the file.
	case start = 0
	/// Counts from the current stream position.
	case current = 1
	/// Counts from the end of the file.
	case end = 2
}

extension PHPFramework {
	/// Opens a local file using a C stream mode such as "r", "w", "a" or "r+", returning nil on failure.
	public func fopen(_ path: String, _ mode: String = "r") -> PHPFileStream? {
		let mode = mode.replacingOccurrences(of: "t", with: "")
		guard !path.contains("\0"), let first = mode.first, "rwaxc".contains(first),
			  mode.dropFirst().allSatisfy({ "b+".contains($0) }),
			  mode.filter({ $0 == "+" }).count <= 1, mode.filter({ $0 == "b" }).count <= 1 else {
			return nil
		}
		if first == "x" || first == "c" {
			let access = mode.contains("+") ? O_RDWR : O_WRONLY
			let exclusive = first == "x" ? O_EXCL : 0
			let descriptor = open(path, access | O_CREAT | exclusive, 0o666)
			guard descriptor >= 0 else { return nil }
			let streamMode = mode.contains("+") ? "r+" : "w"
			guard let pointer = fdopen(descriptor, streamMode) else {
				_ = close(descriptor)
				return nil
			}
			return PHPFileStream(pointer)
		}
		return FilesystemPOSIX.fopen(path, mode).map { PHPFileStream($0) }
	}

	/// Opens a local file URL using the same mode semantics as the path-based API.
	public func fopen(_ url: URL, _ mode: String = "r") -> PHPFileStream? {
		return url.isFileURL ? fopen(url.path, mode) : nil
	}

	/// Closes an open stream and flushes any buffered writes.
	public func fclose(_ stream: PHPFileStream) -> Bool {
		return stream.close() == 0
	}

	/// Tests whether a previous read reached the end of the stream.
	public func feof(_ stream: PHPFileStream) -> Bool {
		return stream.use { FilesystemPOSIX.feof($0) != 0 } ?? true
	}

	/// Flushes buffered writes to the stream’s backing file or pipe.
	public func fflush(_ stream: PHPFileStream) -> Bool {
		return stream.use { FilesystemPOSIX.fflush($0) == 0 } ?? false
	}

	/// Reads a single byte. The result is nil at EOF or on error.
	public func fgetc(_ stream: PHPFileStream) -> UInt8? {
		return stream.use { UInt8(exactly: FilesystemPOSIX.fgetc($0)) }
	}

	/// Reads up to the requested byte count. A successful read at EOF returns empty data.
	public func fread(_ stream: PHPFileStream, _ length: Int) -> Data? {
		guard length >= 0 else { return nil }
		return stream.use { pointer in
			var data = Data()
			var buffer = [UInt8](repeating: 0, count: min(length, 8192))
			while data.count < length {
				let count = FilesystemPOSIX.fread(&buffer, 1, min(length - data.count, buffer.count), pointer)
				guard count > 0 else { break }
				data.append(contentsOf: buffer.prefix(count))
			}
			return ferror(pointer) == 0 ? data : nil
		}
	}

	/// Reads a line as UTF-8, including its line terminator. Invalid UTF-8 yields nil.
	public func fgets(_ stream: PHPFileStream, _ length: Int? = nil) -> String? {
		guard length.map({ $0 > 1 }) ?? true else { return nil }
		let limit = length.map { $0 - 1 } ?? Int.max
		return stream.use { pointer in
			var bytes: [UInt8] = []
			while bytes.count < limit, let byte = UInt8(exactly: FilesystemPOSIX.fgetc(pointer)) {
				bytes.append(byte)
				if byte == 10 { break }
			}
			return bytes.isEmpty ? nil : String(bytes: bytes, encoding: .utf8)
		}
	}

	/// Reads a line and strips HTML tags using the framework’s string function.
	public func fgetss(_ stream: PHPFileStream, _ length: Int? = nil) -> String? {
		return fgets(stream, length).map { strip_tags($0) }
	}

	/// Writes bytes and returns the number accepted by the stream. A limit can cap the write.
	public func fwrite(_ stream: PHPFileStream, _ bytes: Data, _ length: Int? = nil) -> Int? {
		let count = min(bytes.count, length ?? bytes.count)
		guard count >= 0 else { return nil }
		return stream.use { pointer in
			bytes.withUnsafeBytes { buffer in
				guard let base = buffer.baseAddress, count > 0 else { return 0 }
				return FilesystemPOSIX.fwrite(base, 1, count, pointer)
			}
		}
	}

	/// Writes the UTF-8 representation of a string to an open stream.
	public func fwrite(_ stream: PHPFileStream, _ contents: String, _ length: Int? = nil) -> Int? {
		return fwrite(stream, Data(contents.utf8), length)
	}

	/// Writes UTF-8 text through the same stream operation as fwrite.
	public func fputs(_ stream: PHPFileStream, _ contents: String, _ length: Int? = nil) -> Int? {
		return fwrite(stream, contents, length)
	}

	/// Sends remaining bytes to standard output and returns the number written.
	public func fpassthru(_ stream: PHPFileStream) -> Int? {
		return writeRemaining(stream, to: .standardOutput)
	}

	/// Copies the remaining stream through a fixed-size buffer without loading the complete file into memory.
	private func writeRemaining(_ stream: PHPFileStream, to output: FileHandle) -> Int? {
		var count = 0
		while let data = fread(stream, 8192) {
			if data.isEmpty { return count }
			guard writeAll(data, to: output.fileDescriptor) else { return nil }
			count += data.count
		}
		return nil
	}

	/// Writes the entire buffer, resuming after interrupted calls and short writes.
	private func writeAll(_ data: Data, to descriptor: Int32) -> Bool {
		return data.withUnsafeBytes { buffer in
			guard let start = buffer.baseAddress else { return data.isEmpty }
			var written = 0
			while written < buffer.count {
				let count = FilesystemPOSIX.write(descriptor, start.advanced(by: written), buffer.count - written)
				if count < 0 && errno == EINTR { continue }
				guard count > 0 else { return false }
				written += count
			}
			return true
		}
	}

	/// Applies a native advisory lock. Pass LOCK_SH, LOCK_EX, LOCK_UN, or combine a lock with LOCK_NB.
	public func flock(_ stream: PHPFileStream, _ operation: Int32) -> Bool {
		return stream.use { FilesystemPOSIX.lock(fileno($0), operation) == 0 } ?? false
	}

	/// Changes the byte position relative to the selected origin.
	public func fseek(_ stream: PHPFileStream, _ offset: Int64, _ origin: PHPFileSeekOrigin = .start) -> Bool {
		return stream.use { fseeko($0, off_t(offset), origin.rawValue) == 0 } ?? false
	}

	/// Reports the byte position, returning nil for a closed or non-seekable stream.
	public func ftell(_ stream: PHPFileStream) -> Int64? {
		return stream.use { pointer in
			let offset = ftello(pointer)
			return offset >= 0 ? Int64(offset) : nil
		}
	}

	/// Moves the stream to byte zero and clears its EOF and error indicators on success.
	public func rewind(_ stream: PHPFileStream) -> Bool {
		return stream.use { pointer in
			guard fseeko(pointer, 0, Int32(SEEK_SET)) == 0 else { return false }
			clearerr(pointer)
			return true
		} ?? false
	}

	/// Reads metadata from the file descriptor, even if its pathname has changed.
	public func fstat(_ stream: PHPFileStream) -> PHPFileStatus? {
		return stream.use { pointer in
			var info = FilesystemStat()
			return FilesystemPOSIX.fstat(fileno(pointer), &info) == 0 ? PHPFileStatus(info) : nil
		}
	}

	/// Changes the file length without changing the stream position.
	public func ftruncate(_ stream: PHPFileStream, _ length: Int64) -> Bool {
		guard length >= 0 else { return false }
		return stream.use {
			FilesystemPOSIX.fflush($0) == 0 && FilesystemPOSIX.ftruncate(fileno($0), off_t(length)) == 0
		} ?? false
	}

	/// Changes buffering before stream I/O begins. A size of zero selects unbuffered writes.
	public func stream_set_write_buffer(_ stream: PHPFileStream, _ size: Int) -> Bool {
		guard size >= 0 else { return false }
		return stream.use { FilesystemPOSIX.setvbuf($0, nil, size == 0 ? _IONBF : _IOFBF, size) == 0 } ?? false
	}

	/// Sets buffering through the same stream operation as stream_set_write_buffer.
	public func set_file_buffer(_ stream: PHPFileStream, _ size: Int) -> Bool {
		return stream_set_write_buffer(stream, size)
	}

	/// Opens a bidirectional temporary file that the system removes when the stream closes.
	public func tmpfile() -> PHPFileStream? {
		return FilesystemPOSIX.tmpfile().map { PHPFileStream($0) }
	}

	#if os(macOS) || os(Linux)
	/// Opens a pipe to a trusted shell command in read or write mode.
	/// - Important: The shell interprets the command. Do not interpolate untrusted strings.
	public func popen(_ command: String, _ mode: String) -> PHPFileStream? {
		guard ["r", "w"].contains(mode), !command.contains("\0") else { return nil }
		let pipe = Pipe()
		let reading = mode == "r"
		let parent = reading ? pipe.fileHandleForReading : pipe.fileHandleForWriting
		let descriptor = fcntl(parent.fileDescriptor, F_DUPFD_CLOEXEC, 0)
		guard descriptor >= 0 else { return nil }
		guard let pointer = fdopen(descriptor, mode) else {
			_ = close(descriptor)
			return nil
		}

		let process = Process()
		process.executableURL = URL(fileURLWithPath: "/bin/sh")
		process.arguments = ["-c", command]
		if reading {
			process.standardOutput = pipe
		} else {
			process.standardInput = pipe
		}

		do {
			try process.run()
			if #available(macOS 10.15, *) {
				try? pipe.fileHandleForReading.close()
				try? pipe.fileHandleForWriting.close()
			} else {
				pipe.fileHandleForReading.closeFile()
				pipe.fileHandleForWriting.closeFile()
			}
			return PHPFileStream(pointer) {
				process.waitUntilExit()
				return process.terminationReason == .exit
					? process.terminationStatus << 8 : process.terminationStatus
			}
		} catch {
			_ = FilesystemPOSIX.fclose(pointer)
			return nil
		}
	}
	#endif

	/// Closes a process pipe and returns its native wait status.
	public func pclose(_ stream: PHPFileStream) -> Int32? {
		return stream.close(requireProcess: true)
	}
}

/// Holds the server-validated temporary upload paths for one HTTP request.
///
/// A transport adapter must create this context from files received in an HTTP POST body.
/// The paths must be server-generated and kept in a server-controlled upload directory.
public final class PHPUploadContext {
	private let lock = NSLock()
	private var paths: Set<String>

	/// Creates the request-scoped context from trusted upload metadata.
	public init(verifiedPOSTUploads: Set<String>) {
		paths = verifiedPOSTUploads
	}

	/// Tests whether the adapter registered the exact temporary pathname for this request.
	fileprivate func contains(_ path: String) -> Bool {
		lock.lock()
		defer { lock.unlock() }
		return paths.contains(path)
	}

	/// Consumes the source only after a successful move, so a failed move can be retried.
	fileprivate func move(_ source: String, to destination: String, using filesystem: PHPFramework) -> Bool {
		lock.lock()
		defer { lock.unlock() }
		guard source != destination, paths.contains(source), filesystem.filetype(source) == "file",
			  filesystem.rename(source, destination) else {
			return false
		}
		paths.remove(source)
		return true
	}
}

/// The lexical components of a pathname. Values do not depend on files existing.
public struct PHPPathInfo {
	/// The path containing the final component.
	public let dirname: String
	/// The complete final component, including an extension.
	public let basename: String
	/// The suffix after the final dot if one is present.
	public let pathExtension: String?
	/// The final component with its last extension removed.
	public let filename: String
}

extension PHPFramework {
	/// Checks whether the request’s trusted upload context recognizes this pathname.
	public func is_uploaded_file(_ path: String, in request: PHPUploadContext) -> Bool {
		return request.contains(path) && filetype(path) == "file"
	}

	/// Renames a request-verified upload and consumes its registration on success.
	/// - Note: The destination must be on the same filesystem for an atomic move.
	public func move_uploaded_file(_ source: String, _ destination: String, in request: PHPUploadContext) -> Bool {
		return request.move(source, to: destination, using: self)
	}

	/// Splits a pathname into its directory, base name, last extension, and filename.
	public func pathinfo(_ path: String) -> PHPPathInfo {
		let base = basename(path)
		let dot = base.lastIndex(of: ".")
		return PHPPathInfo(
			dirname: dirname(path),
			basename: base,
			pathExtension: dot.map { String(base[base.index(after: $0)...]) },
			filename: dot.map { String(base[..<$0]) } ?? base
		)
	}

	/// Reads a comma-separated record with doubled-enclosure escapes.
	/// - Parameter escape: Enable a legacy escape byte, typically a backslash, for inputs that use it.
	/// - Returns: The fields, or nil at EOF, on invalid UTF-8, or for an unterminated quoted field.
	public func fgetcsv(
		_ stream: PHPFileStream,
		separator: UInt8 = 44,
		enclosure: UInt8 = 34,
		escape: UInt8? = nil
	) -> [String]? {
		guard separator != enclosure, separator != 10, enclosure != 10 else { return nil }
		return stream.use { pointer in
			var record: [[UInt8]] = []
			var field: [UInt8] = []
			var enclosed = false
			var sawInput = false
			while let byte = UInt8(exactly: FilesystemPOSIX.fgetc(pointer)) {
				sawInput = true
				if enclosed, byte == enclosure {
					let next = FilesystemPOSIX.fgetc(pointer)
					if next == Int32(enclosure) {
						field.append(byte)
					} else {
						enclosed = false
						if next != EOF { ungetc(next, pointer) }
					}
				} else if enclosed, byte == escape {
					field.append(byte)
					guard let next = UInt8(exactly: FilesystemPOSIX.fgetc(pointer)) else { return nil }
					field.append(next)
				} else if enclosed {
					field.append(byte)
				} else if byte == separator {
					record.append(field)
					field.removeAll(keepingCapacity: true)
				} else if byte == 10 {
					break
				} else if byte == 13 {
					let next = FilesystemPOSIX.fgetc(pointer)
					if next == 10 || next == EOF { break }
					ungetc(next, pointer)
					field.append(byte)
				} else if byte == enclosure, field.allSatisfy({ $0 == 32 || $0 == 9 }) {
					field.removeAll(keepingCapacity: true)
					enclosed = true
				} else {
					field.append(byte)
				}
			}
			guard sawInput, !enclosed, ferror(pointer) == 0 else { return nil }
			record.append(field)
			let decoded = record.compactMap { String(bytes: $0, encoding: .utf8) }
			return decoded.count == record.count ? decoded : nil
		}
	}

	/// Formats a record, doubles embedded enclosure characters, and appends the requested terminator.
	/// - Returns: The number of bytes accepted by the stream, or nil for an invalid delimiter or closed stream.
	public func fputcsv(
		_ stream: PHPFileStream,
		_ fields: [String],
		separator: UInt8 = 44,
		enclosure: UInt8 = 34,
		terminator: String = "\n"
	) -> Int? {
		guard separator != enclosure, separator != 10, enclosure != 10 else { return nil }
		var bytes = Data()
		for (index, field) in fields.enumerated() {
			if index > 0 { bytes.append(separator) }
			let enclosed = field.utf8.contains {
				$0 == separator || $0 == enclosure || $0 == 10 || $0 == 13 || $0 == 32 || $0 == 9 || $0 == 92
			}
			if enclosed { bytes.append(enclosure) }
			for byte in field.utf8 {
				if byte == enclosure { bytes.append(enclosure) }
				bytes.append(byte)
			}
			if enclosed { bytes.append(enclosure) }
		}
		bytes.append(contentsOf: terminator.utf8)
		return fwrite(stream, bytes)
	}

	/// Parses one UTF-8 line using common scanf conversions for strings, bytes, integers, and floating-point values.
	/// - Returns: The values consumed before the first mismatch. A closed stream or EOF returns nil.
	public func fscanf(_ stream: PHPFileStream, _ format: String) -> [String]? {
		guard var input = fgets(stream)?[...] else { return nil }
		var remaining = format[...]
		var values: [String] = []
		while let symbol = remaining.popFirst() {
			if symbol.isWhitespace {
				input = input.drop(while: \.isWhitespace)
			} else if symbol == "%", remaining.first != "%" {
				let suppressed = remaining.first == "*"
				if suppressed { remaining.removeFirst() }
				let digits = remaining.prefix(while: \.isASCIIWholeNumber)
				let width = digits.isEmpty ? nil : Int(digits)
				remaining = remaining.dropFirst(digits.count)
				guard let conversion = remaining.popFirst(), let result = scanField(&input, conversion, width) else {
					break
				}
				if !suppressed { values.append(result) }
			} else {
				if symbol == "%" { remaining.removeFirst() }
				guard input.popFirst() == symbol else { break }
			}
		}
		return values
	}

	/// Consumes the longest prefix accepted by the selected scanf conversion.
	private func scanField(_ input: inout Substring, _ conversion: Character, _ width: Int?) -> String? {
		if conversion != "c" { input = input.drop(while: \.isWhitespace) }
		let search = input.prefix(width ?? (conversion == "c" ? 1 : input.count))
		guard !search.isEmpty else { return nil }
		let pattern: String
		switch conversion {
		case "c": pattern = #"(?s)^.+"#
		case "s": pattern = #"^\S+"#
		case "d", "u": pattern = #"^[+-]?[0-9]+"#
		case "i": pattern = #"^[+-]?(?:0[xX][0-9a-fA-F]+|0[0-7]*|[1-9][0-9]*)"#
		case "x", "X": pattern = #"^[+-]?(?:0[xX])?[0-9a-fA-F]+"#
		case "o": pattern = #"^[+-]?[0-7]+"#
		case "e", "E", "f", "F", "g", "G":
			pattern = #"^[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?"#
		default: return nil
		}

		guard let match = search.range(of: pattern, options: .regularExpression) else { return nil }
		let result = String(input[match])
		input = input[match.upperBound...]
		return result
	}
}

private extension Character {
	/// Restricts width prefixes to the ASCII digits recognized by scanf.
	var isASCIIWholeNumber: Bool {
		return isASCII && isWholeNumber
	}
}

/// Represents a scalar, indexed entry, or section in a parsed INI document.
public indirect enum PHPINIValue: Equatable {
	/// A scalar value after removing its quotes and interpreting standard INI literals.
	case string(String)
	/// Entries indexed by either explicit keys or incrementing numeric keys.
	case array([String: String])
	/// Entries grouped under a section header when section processing is enabled.
	case section([String: PHPINIValue])
}

extension PHPFramework {
	/// Parses a UTF-8 INI file. A missing, unreadable, or malformed file returns nil.
	public func parse_ini_file(_ path: String, _ processSections: Bool = false) -> [String: PHPINIValue]? {
		guard let contents = try? String(contentsOfFile: path, encoding: .utf8) else { return nil }
		return parse_ini_string(contents, processSections)
	}

	/// Parses INI assignments, comments, sections, and keyed or unkeyed array entries.
	/// - Parameters:
	///   - source: UTF-8 text with literal scalar values and optional section headers.
	///   - processSections: Preserve section groups instead of flattening them.
	/// - Note: Values are parsed as strings without PHP runtime constants or expression evaluation.
	/// - Returns: The parsed values, or nil for malformed sections, quoting, or assignments.
	public func parse_ini_string(_ source: String, _ processSections: Bool = false) -> [String: PHPINIValue]? {
		var document: [String: PHPINIValue] = [:]
		var current: [String: PHPINIValue] = [:]
		var section: String?
		for rawLine in source.components(separatedBy: .newlines) {
			guard let line = iniWithoutComment(rawLine) else { return nil }
			if line.isEmpty { continue }
			if line.first == "[" {
				guard line.last == "]", line.count > 2 else { return nil }
				if processSections {
					if let section { document[section] = .section(current) }
					let title = String(line.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
					guard !title.isEmpty else { return nil }
					section = title
					if case .section(let existing) = document[title] {
						current = existing
					} else {
						current = [:]
					}
				}
				continue
			}

			guard let equals = line.firstIndex(of: "=") else { return nil }
			let key = String(line[..<equals]).trimmingCharacters(in: .whitespaces)
			let value = String(line[line.index(after: equals)...]).trimmingCharacters(in: .whitespaces)
			let normalized = iniValue(value)
			if section == nil {
				guard iniSet(normalized, key: key, in: &document) else { return nil }
			} else {
				guard iniSet(normalized, key: key, in: &current) else { return nil }
			}
		}

		if let section { document[section] = .section(current) }
		return document
	}

	/// Removes comments outside quoted fields while preserving backslash-escaped quotes.
	private func iniWithoutComment(_ line: String) -> String? {
		var quote: Character?
		var escaped = false
		for index in line.indices {
			let character = line[index]
			if escaped {
				escaped = false
			} else if quote == character {
				quote = nil
			} else if quote != nil, character == "\\" {
				escaped = true
			} else if quote == nil {
				if character == "\"" || character == "'" {
					quote = character
				} else if character == ";" || character == "#" {
					return String(line[..<index]).trimmingCharacters(in: .whitespaces)
				}
			}
		}
		return quote == nil ? line.trimmingCharacters(in: .whitespaces) : nil
	}

	/// Converts standard INI literals while keeping quoted values literal.
	private func iniValue(_ value: String) -> String {
		if let first = value.first, first == value.last, first == "\"" || first == "'" {
			return value.dropFirst().dropLast().replacingOccurrences(of: "\\" + String(first), with: String(first))
		}
		switch value.lowercased() {
		case "true", "on", "yes": return "1"
		case "false", "off", "no", "null", "none": return ""
		default: return value
		}
	}

	/// Stores a value or indexes it under the bracketed portion of its key.
	private func iniSet(_ value: String, key: String, in values: inout [String: PHPINIValue]) -> Bool {
		guard !key.isEmpty else { return false }
		guard let bracket = key.firstIndex(of: "[") else {
			values[key] = .string(value)
			return true
		}

		guard key.last == "]" else { return false }
		let name = String(key[..<bracket]).trimmingCharacters(in: .whitespaces)
		guard !name.isEmpty else { return false }
		var index = iniValue(String(key[key.index(after: bracket)..<key.index(before: key.endIndex)]))
		var entries: [String: String] = [:]
		if case .array(let existing) = values[name] { entries = existing }
		if index.isEmpty {
			let maximum = entries.keys.compactMap { Int($0) }.max() ?? -1
			guard maximum < Int.max else { return false }
			index = String(max(0, maximum + 1))
		}
		entries[index] = value
		values[name] = .array(entries)
		return true
	}
}
