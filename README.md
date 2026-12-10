# expo-file-system: File.move with overwrite can leave no file on iOS

A minimal reproduction for an expo-file-system bug on iOS.

On iOS, `file.move(target, { overwrite: true })` deletes `target`, then moves `file`. If the app is killed between those two calls, `target` is missing. Apps that save safely write a temporary file and move it over the real one, so they can lose that file.

The app in [App.tsx](App.tsx) does that in a loop: write `temp-N`, then move it over `target.txt` with `overwrite: true`. When it next opens, it checks whether `target.txt` survived and counts the result.

## Run it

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

The script launches the app, which starts saving straight away. It kills the app at a random moment, then repeats. At the end it prints the counts.

## Results

iPhone 17 Simulator, iOS 27.0, expo-file-system 58.0.17, release build:

| expo-file-system | Kills | `target.txt` missing |
| --- | --- | --- |
| 58.0.17 as published | 60 | 8 |
| with the fix (`rename(2)` over the target) | 50 | 0 |

Expected: `target.txt` always holds either the old or the new contents.

Android is not affected. Its `move` with overwrite is a single `Files.move(..., REPLACE_EXISTING)`, which replaces the file in one step.

## Testing the fix

Precompiled Expo modules are used by default, so changes to `node_modules/expo-file-system` are ignored. To build it from source, set `"EXPO_USE_PRECOMPILED_MODULES": "false"` in `ios/Podfile.properties.json`, then run `pod install` in `ios/` before building.
