const { execFileSync } = require('node:child_process');
const simctl = (...args) => execFileSync('xcrun', ['simctl', ...args], { encoding: 'utf8' });
const NAME = 'Dev Machine iPhone';
const devices = JSON.parse(simctl('list', 'devices', 'available', '--json')).devices;
if (Object.values(devices).flat().some(d => d.name === NAME && d.isAvailable)) {
  console.log(`Reusing ${NAME}`);
  process.exit(0);
}
const encode = version => String(version ?? '').split('.').reduce((n, v, i) => n + (Number(v) || 0) * [65536, 256, 1][i], 0);
const allTypes = JSON.parse(simctl('list', 'devicetypes', '--json')).devicetypes;
// Prefer the runtime's own compatibility list; device-specific runtimes (e.g. iOS-27-2-iPhone19-4) support only a few models.
const iphonesFor = runtime => {
  const listed = runtime.supportedDeviceTypes;
  const types = Array.isArray(listed) ? listed : allTypes.filter(t =>
    (t.minRuntimeVersion === undefined || t.minRuntimeVersion <= encode(runtime.version)) &&
    (t.maxRuntimeVersion === undefined || t.maxRuntimeVersion >= encode(runtime.version)));
  return types.filter(t => (t.productFamily ?? (t.name.startsWith('iPhone') ? 'iPhone' : '')) === 'iPhone' && t.name.startsWith('iPhone'));
};
const runtimes = JSON.parse(simctl('list', 'runtimes', '--json')).runtimes
  .filter(r => r.isAvailable && r.identifier.includes('.iOS-'))
  .map(r => ({ runtime: r, iphones: iphonesFor(r) }))
  .filter(c => c.iphones.length)
  .sort((a, b) => b.runtime.version.localeCompare(a.runtime.version, undefined, { numeric: true }) ||
    b.iphones.length - a.iphones.length);
const choice = runtimes[0];
if (!choice) throw new Error('No compatible iOS runtime/iPhone device type; check Xcode Components.');
// Pick the newest standard iPhone; fall back to the newest model of any variant.
const byNewest = (a, b) => (b.minRuntimeVersion ?? 0) - (a.minRuntimeVersion ?? 0) ||
  b.name.localeCompare(a.name, undefined, { numeric: true });
const sorted = [...choice.iphones].sort(byNewest);
const type = sorted.find(t => /^iPhone \d+$/.test(t.name)) ?? sorted[0];
console.log(simctl('create', NAME, type.identifier, choice.runtime.identifier).trim());
