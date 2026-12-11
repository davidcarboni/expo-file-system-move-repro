// Overwrites target.txt in a loop, until it's killed.
//   expo:   what expo-file-system's File.move(target, { overwrite: true }) does on iOS:
//           delete the target, then move the new file in (FileSystemPath.move(to:options:))
//   rename: the fix: rename(2), which replaces the target in one step
// target.txt must exist before it starts (run.sh creates it), so a missing target can only come from a move.
// Usage: move-kill-test <expo|rename> <folder>
import Foundation

let mode = CommandLine.arguments[1]
let folder = URL(fileURLWithPath: CommandLine.arguments[2])
let target = folder.appendingPathComponent("target.txt")

var i = 0
while true {
  i += 1
  let temp = folder.appendingPathComponent("temp-\(i)")
  try "save \(i)".write(to: temp, atomically: false, encoding: .utf8)
  if mode == "expo" {
    if FileManager.default.fileExists(atPath: target.path) {
      try FileManager.default.removeItem(at: target)
    }
    try FileManager.default.moveItem(at: temp, to: target)
  } else {
    guard rename(temp.path, target.path) == 0 else { fatalError("rename failed") }
  }
}
