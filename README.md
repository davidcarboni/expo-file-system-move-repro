# expo-file-system: File.move with overwrite can leave no file on iOS

A minimal reproduction for an expo-file-system bug on iOS.

On iOS, `file.move(target, { overwrite: true })` deletes `target`, then moves `file`. If the app is killed between those two calls, `target` is missing. Apps that save safely write a temporary file and move it over the real one, so they can lose that file.

There are two reproductions:

- **[swift/](swift/)**: a small Swift program that makes the same two calls as expo-file-system. It runs on a Mac in about a minute, with no build or simulator. Start here.
- **The app**: an Expo app that does the same with `File.move`, for the iOS Simulator or a device.

## Quickest: the Swift program

[swift/move-kill-test.swift](swift/move-kill-test.swift) overwrites `target.txt` in a loop. In `expo` mode it does what `FileSystemPath.move(to:options:)` does: `FileManager.removeItem`, then `FileManager.moveItem`. In `rename` mode it calls `rename(2)` instead. [swift/run.sh](swift/run.sh) kills it at a random moment, many times over, and counts how often `target.txt` is missing.

```sh
swift/run.sh expo 200     # what expo-file-system does today
swift/run.sh rename 200   # with the fix
```

It needs Xcode's command line tools. On an Apple Silicon Mac with APFS:

| Mode | Kills | `target.txt` missing |
| --- | --- | --- |
| `expo` | 200 | 49 |
| `expo` | 200 | 45 |
| `rename` | 200 | 0 |
| `rename` | 200 | 0 |

macOS and iOS share the same kernel, file system and Foundation calls. The app below shows the same result on the iOS Simulator.

### Behaviour check

[swift/behaviour-check.swift](swift/behaviour-check.swift) checks that the fix changes nothing else. It holds a copy of the fixed `move`, and checks a file over a file, a file to an empty path, a file over a folder (empty or not) and a folder over a folder.

```sh
cd swift && xcrun swiftc behaviour-check.swift -o behaviour-check && ./behaviour-check
```

## The app

The app in [App.tsx](App.tsx) does the same with expo-file-system: write `temp-N`, then `temp.move(target, { overwrite: true })`. When it next opens, it checks whether `target.txt` survived and counts the result.

Use a development or release build. Expo Go works too, but the scripted test needs a build installed on a simulator.

```sh
npm install
npx expo run:ios --configuration Release
```

### By hand

1. Tap **Start saving**.
2. Kill the app: swipe it away in the app switcher, or stop it in Xcode.
3. Open the app again. It shows how many times it was killed during the loop, and how many times `target.txt` was missing afterwards.
4. Repeat. `target.txt` goes missing after roughly 1 kill in 10.

### Scripted, on the iOS Simulator

```sh
./kill-loop.sh 50            # 50 runs on the booted simulator
./kill-loop.sh 50 <udid>     # or on a given simulator
```

The script launches the app, which starts saving straight away. It kills the app at a random moment, checks `target.txt`, prints the count so far, then repeats.

The app saves much more slowly than the Swift program, so the gap is a smaller share of its time. Expect fewer misses, and use more runs.

## App results

iPhone 17 Simulator, iOS 27.0, expo-file-system 58.0.17, release build. Each row is one batch of runs:

| expo-file-system | Kills | `target.txt` missing |
| --- | --- | --- |
| 58.0.17 as published | 30 | 3 |
| 58.0.17 as published | 30 | 5 |
| 58.0.17 as published | 100 | 11 |
| with the fix (`rename(2)` over the target) | 50 | 0 |
| with the fix (`rename(2)` over the target) | 200 | 0 |

Expected: `target.txt` always holds either the old or the new contents.

Android is not affected. Its `move` with overwrite is a single `Files.move(..., REPLACE_EXISTING)`, which replaces the file in one step.

## Testing the fix

Precompiled Expo modules are used by default, so changes to `node_modules/expo-file-system` are ignored. To build it from source, set `"EXPO_USE_PRECOMPILED_MODULES": "false"` in `ios/Podfile.properties.json`, then run `pod install` in `ios/` before building.
