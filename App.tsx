import { useEffect, useRef, useState } from 'react';
import { Button, StyleSheet, Text, View } from 'react-native';
import { Directory, File, Paths } from 'expo-file-system';

// Each save writes a temporary file, then moves it over the target with `overwrite: true`.
// If the app is killed during a save, the target should still hold the old or the new contents.
const dir = new Directory(Paths.document, 'repro');
const target = new File(dir, 'target.txt');
const running = new File(dir, 'running'); // Exists while the loop runs, so the next launch knows the app was killed
const results = new File(dir, 'results.json');
const autostart = new File(dir, 'autostart'); // kill-loop.sh creates this, so the app starts saving as soon as it opens

type Results = { kills: number; missing: number };

function readResults(): Results {
  return results.exists ? JSON.parse(results.textSync()) : { kills: 0, missing: 0 };
}

/** Runs at launch: if the loop was running when the app was killed, check the target is still there. */
function checkLastRun(): Results {
  if (!dir.exists) dir.create();
  const r = readResults();
  if (running.exists) {
    r.kills += 1;
    if (!target.exists) r.missing += 1;
    results.writeSync(JSON.stringify(r));
    running.delete();
  }
  return r;
}

export default function App() {
  const [r, setR] = useState<Results>({ kills: 0, missing: 0 });
  const [saves, setSaves] = useState(0);
  const started = useRef(false);

  async function start() {
    if (started.current) return;
    started.current = true;
    if (!target.exists) target.writeSync('start');
    running.writeSync('');
    for (let i = 1; ; i++) {
      const temp = new File(dir, `temp-${i}`);
      temp.writeSync(`save ${i}`);
      await temp.move(target, { overwrite: true });
      if (i % 100 === 0) setSaves(i);
    }
  }

  function reset() {
    if (results.exists) results.delete();
    setR(readResults());
  }

  useEffect(() => {
    setR(checkLastRun());
    if (autostart.exists) start();
  }, []);

  return (
    <View style={styles.container}>
      <Text style={styles.title}>File.move overwrite repro</Text>
      <Text testID="results" style={styles.result}>Killed during the loop: {r.kills}</Text>
      <Text style={styles.result}>Target missing after a kill: {r.missing}</Text>
      <Text style={styles.saves}>{saves > 0 ? `Saving... ${saves} saves` : 'Not running'}</Text>
      <Button title="Start saving" onPress={start} />
      <Button title="Reset counts" onPress={reset} />
      <Text style={styles.help}>Tap Start saving, then kill the app (swipe it away, or stop it in Xcode). Open it again to see the result. Repeat.</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#fff', alignItems: 'center', justifyContent: 'center', padding: 24, gap: 12 },
  title: { fontSize: 20, fontWeight: '600' },
  result: { fontSize: 18 },
  saves: { color: '#666' },
  help: { color: '#666', textAlign: 'center', marginTop: 12 },
});
