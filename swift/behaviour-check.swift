// Checks that the fixed move still behaves like the current one, apart from never leaving the destination missing.
// `move` below is a copy of FileSystemPath.move(to:options:) with the fix, minus Expo's permission and path checks.
// The class has its own rename(_:) method, as Expo's does, so the fix must call Darwin.rename.
// Usage: xcrun swiftc behaviour-check.swift -o behaviour-check && ./behaviour-check
import Foundation

class FileSystemPath {
  var url: URL
  init(url: URL) { self.url = url }
  func rename(_ newName: String) throws {}

  func move(to destinationUrl: URL) throws {
    if FileManager.default.fileExists(atPath: destinationUrl.path) {
      if self is FileSystemFile && Darwin.rename(url.path, destinationUrl.path) == 0 {
        url = destinationUrl
        return
      }
      try FileManager.default.removeItem(at: destinationUrl)
    }
    try FileManager.default.moveItem(at: url, to: destinationUrl)
    url = destinationUrl
  }
}
class FileSystemFile: FileSystemPath {}

let fm = FileManager.default
let root = fm.temporaryDirectory.appendingPathComponent("behaviour-check-\(UUID().uuidString)")
try fm.createDirectory(at: root, withIntermediateDirectories: true)
defer { try? fm.removeItem(at: root) }
var failures = 0

func write(_ text: String, _ name: String) throws -> URL {
  let url = root.appendingPathComponent(name)
  try text.write(to: url, atomically: false, encoding: .utf8)
  return url
}
func read(_ url: URL) -> String? { try? String(contentsOf: url, encoding: .utf8) }
func check(_ name: String, _ ok: Bool) {
  print("\(ok ? "PASS" : "FAIL")  \(name)")
  if !ok { failures += 1 }
}

// A file over a file: rename replaces it
do {
  let target = try write("old", "a-target.txt")
  let source = try write("new", "a-source.txt")
  let file = FileSystemFile(url: source)
  try file.move(to: target)
  check("A file over a file replaces it", read(target) == "new")
  check("The source is gone", !fm.fileExists(atPath: source.path))
  check("The File's URL is now the destination", file.url == target)
}

// A file to a path with nothing there: a plain move, as before
do {
  let source = try write("new", "b-source.txt")
  let target = root.appendingPathComponent("b-target.txt")
  let file = FileSystemFile(url: source)
  try file.move(to: target)
  check("A file to an empty path moves it", read(target) == "new" && file.url == target)
}

// A file over a folder with something in it: rename fails, so it deletes the folder, then moves, as before
do {
  let folder = root.appendingPathComponent("c-folder")
  try fm.createDirectory(at: folder, withIntermediateDirectories: true)
  try "x".write(to: folder.appendingPathComponent("inside.txt"), atomically: false, encoding: .utf8)
  let source = try write("new", "c-source.txt")
  try FileSystemFile(url: source).move(to: folder)
  check("A file over a non-empty folder falls back to delete, then move", read(folder) == "new")
}

// A file over an empty folder: rename fails, so the fallback runs, as before
do {
  let folder = root.appendingPathComponent("d-folder")
  try fm.createDirectory(at: folder, withIntermediateDirectories: true)
  let source = try write("new", "d-source.txt")
  try FileSystemFile(url: source).move(to: folder)
  check("A file over an empty folder falls back to delete, then move", read(folder) == "new")
}

// A folder over a folder: not a FileSystemFile, so it never tries rename, as before
do {
  let target = root.appendingPathComponent("e-target")
  let source = root.appendingPathComponent("e-source")
  try fm.createDirectory(at: target, withIntermediateDirectories: true)
  try fm.createDirectory(at: source, withIntermediateDirectories: true)
  try "x".write(to: source.appendingPathComponent("inside.txt"), atomically: false, encoding: .utf8)
  let folder = FileSystemPath(url: source)
  try folder.move(to: target)
  check("A folder over a folder replaces it", read(target.appendingPathComponent("inside.txt")) == "x" && folder.url == target)
}

print(failures == 0 ? "All checks passed" : "\(failures) checks failed")
exit(failures == 0 ? 0 : 1)
