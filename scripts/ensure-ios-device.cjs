const { execFileSync } = require('node:child_process');
const simctl = (...args) => execFileSync('xcrun', ['simctl', ...args], { encoding: 'utf8' });
const devices = JSON.parse(simctl('list', 'devices', 'available', '--json')).devices;
if (Object.values(devices).flat().some(d => d.name === 'Dev Machine iPhone' && d.isAvailable)) {
  console.log('Reusing Dev Machine iPhone');
} else {
  const runtimes = JSON.parse(simctl('list', 'runtimes', '--json')).runtimes;
  const runtime = runtimes.filter(r => r.isAvailable && r.identifier.includes('.iOS-'))
    .sort((a, b) => b.version.localeCompare(a.version, undefined, { numeric: true }))[0];
  const types = JSON.parse(simctl('list', 'devicetypes', '--json')).devicetypes;
  const type = types.filter(t => t.name.startsWith('iPhone') &&
    (t.minRuntimeVersion === undefined || t.minRuntimeVersion <= runtime?.version?.split('.').reduce((n, v, i) => n + Number(v) * [65536, 256, 1][i], 0)) &&
    (t.maxRuntimeVersionString === undefined || t.maxRuntimeVersionString === '65535.255.255' ||
      t.maxRuntimeVersionString.localeCompare(runtime?.version ?? '', undefined, { numeric: true }) >= 0)).at(-1);
  if (!runtime || !type) throw new Error('No compatible iOS runtime/iPhone device type; check Xcode Components.');
  console.log(simctl('create', 'Dev Machine iPhone', type.identifier, runtime.identifier).trim());
}
