const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { options, pickIOS, smokeApp, validPNG, acceptReady, Commands, SmokeCheck, main } = require('../scripts/expo-smoke.cjs');
const png = Buffer.from([137,80,78,71,13,10,26,10,1,2,3]);
const inventory = { devices: { 'com.apple.CoreSimulator.SimRuntime.iOS-27-1': [{name:'Dev Machine iPhone',udid:'fixture-ios',isAvailable:true,state:'Booted'}] } };
class FakeCommands {
  constructor(directory, failure) { this.directory = directory; this.failure = failure; this.calls = []; }
  async run(command, args) {
    this.calls.push([command, ...args]);
    if (command === 'pod' && this.failure === 'preflight') throw Error('pod missing');
    if (command === 'npx' && args.includes('create-expo-app@latest')) {
      const app = args[2];
      fs.mkdirSync(path.join(app,'node_modules','expo','bin'), {recursive:true});
      fs.writeFileSync(path.join(app,'package.json'), '{}');
      fs.writeFileSync(path.join(app,'app.json'), '{"expo":{}}');
      fs.writeFileSync(path.join(app,'node_modules','expo','package.json'), '{"name":"expo","version":"57.0.0"}');
      if (this.failure !== 'missing-cli') fs.writeFileSync(path.join(app,'node_modules','expo','bin','cli'), '');
    }
    if (args.includes('run:ios') && this.failure === 'ios-build') throw Error('iOS build failed');
    if (args.includes('--version') && command === process.execPath) return Buffer.from('57.0.0');
    if (command === 'emulator') return Buffer.from('Dev_Machine_API_36\n');
    if (command === 'xcrun') {
      if (args.includes('--json')) return Buffer.from(JSON.stringify(inventory));
      if (args[1] === 'launch') { if (this.failure !== 'ios-mount') this.runner.ready.add('ios'); return Buffer.from('bundle: 123'); }
      if (args.includes('screenshot')) fs.writeFileSync(args.at(-1), png);
    }
    if (command === 'adb') {
      if (args[0] === 'devices') return Buffer.from(this.failure === 'cold-emulator' ? 'List of devices attached\n' : 'List of devices attached\nemulator-5554\tdevice\n');
      if (args.includes('--list') && this.failure === 'reverse-collision') return Buffer.from('emulator-5554 tcp:49202 tcp:8081');
      if (args.includes('name')) return Buffer.from('Dev_Machine_API_36\nOK\n');
      if (args.includes('sys.boot_completed')) return Buffer.from('1');
      if (args.includes('start')) this.runner.ready.add('android');
      if (args.includes('pidof')) return Buffer.from('456');
      if (args.includes('screencap')) return this.failure === 'android-screenshot' ? Buffer.from('error') : png;
    }
    return Buffer.alloc(0);
  }
  launch(command,args) { this.calls.push([command,...args]); return {exitCode:null,unref(){}}; }
  async stop(child) { this.calls.push(['stop', child]); }
}
class FakeSmoke extends SmokeCheck {
  async preflight() {
    // Exercise inventory/command logic on macOS; avoid a host OS gate on Linux CI.
    if (process.platform === 'darwin') return super.preflight();
    this.iosDevice = pickIOS(inventory, this.opts.iosDevice);
    await this.io.run('pod',['--version']);
  }
  async afterLayout() {}
  async allocateEmulatorPort() { return 5556; }
  async startReadiness() { return 49201; }
  async startMetro() { this.metroPort = 49202; this.metro = { exitCode:null }; }
  async waitFor(label, predicate) { if (!await predicate()) throw Error(`Timed out waiting for ${label}`); }
}
async function fixture(t, failure) {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(),'expo-smoke-test-'));
  t.after(() => fs.rmSync(directory, {recursive:true,force:true}));
  const io = new FakeCommands(directory, failure);
  const runner = new FakeSmoke(options([]), io, directory); io.runner = runner;
  return {directory,io,runner};
}
test('CLI options reject project paths/unknown flags and do not overwrite output', async t => {
  assert.throws(() => options(['/path/to/app']), /Invalid option/);
  assert.throws(() => options(['--output']), /Invalid option/);
  assert.equal(options(['--ios-device','fixture-ios']).iosDevice,'fixture-ios');
  const dir = fs.mkdtempSync(path.join(os.tmpdir(),'expo-existing-'));
  t.after(() => fs.rmSync(dir,{recursive:true,force:true}));
  await assert.rejects(main(['--output',dir]), /EEXIST/);
});
test('only an exact available iOS match is selected', () => {
  assert.equal(pickIOS(inventory,'fixture-ios').name,'Dev Machine iPhone');
  assert.throws(() => pickIOS(inventory,'someone-elses-device'), /found 0/);
  const duplicate = structuredClone(inventory); Object.values(duplicate.devices)[0].push({...Object.values(duplicate.devices)[0][0], udid:'other'});
  assert.throws(() => pickIOS(duplicate,'Dev Machine iPhone'), /found 2/);
});
test('readiness rejects stale/foreign tokens, unknown platform and wrong path', () => {
  const ready = new Set();
  for (const url of ['/ready?token=other&platform=ios','/ready?token=current&platform=web','/status?token=current&platform=android']) assert.equal(acceptReady(url,'current',ready),false);
  assert.equal(ready.size,0);
  assert.equal(acceptReady('/ready?token=current&platform=ios','current',ready),true);
  assert.deepEqual([...ready],['ios']);
  assert.match(smokeApp(12345,'current'), /onLayout/);
  assert.match(smokeApp(12345,'current'), /127\.0\.0\.1:12345\/ready/);
  assert.equal(validPNG(Buffer.from('not an image')),false);
});
test('fresh app verifies installed CLI and both mounted apps, screenshots and isolated cleanup', async t => {
  const {directory,io,runner} = await fixture(t);
  assert.equal(await runner.run(),0);
  const report = JSON.parse(fs.readFileSync(path.join(directory,'report.json')));
  assert.equal(report.status,'passed');
  assert.equal(report.expoCLI,'57.0.0');
  assert.equal(report.network.metroPort,49202);
  for (const platform of ['ios','android']) {
    assert.equal(report.platforms[platform].status,'passed');
    assert.ok(report.platforms[platform].mountedAt);
    assert.ok(validPNG(fs.readFileSync(report.platforms[platform].screenshot)));
  }
  // Expo CLI rejects --no-bundler with --port; --port alone reuses the already-running smoke Metro.
  for (const run of ['run:ios','run:android']) {
    const call = io.calls.find(c => c.includes(run));
    assert.ok(call && call.includes('--port') && !call.includes('--no-bundler'), run);
  }
  const jsLocation = io.calls.findIndex(c => c.includes('RCT_jsLocation'));
  assert.ok(jsLocation >= 0 && io.calls[jsLocation].includes('localhost:49202'), 'iOS app points at smoke Metro');
  assert.ok(jsLocation < io.calls.findIndex(c => c[0]==='xcrun'&&c[2]==='launch'), 'Metro location is set before launch');
  assert.equal(io.calls.filter(c=>c.includes('--remove')).length,2);
  assert.ok(!io.calls.some(c=>c.includes('kill-server')||c.includes('shutdown')||c.includes('-wipe-data')));
  assert.ok(!io.calls.some(c=>c[0]==='emulator'&&c.includes('-avd')), 'reuse selected running AVD');
});
for (const failure of ['preflight','missing-cli','ios-build','ios-mount','android-screenshot','reverse-collision']) {
  test(`cannot report success after ${failure}`, async t => {
    const {directory,io,runner} = await fixture(t,failure);
    assert.equal(await runner.run(),1);
    const report = JSON.parse(fs.readFileSync(path.join(directory,'report.json')));
    assert.equal(report.status,'failed');
    if (failure === 'preflight') assert.ok(!io.calls.some(c=>c.includes('create-expo-app@latest')));
    if (failure.startsWith('ios-')) assert.equal(report.platforms.android.status,'passed','still check Android after iOS failure');
    if (failure === 'ios-mount') assert.ok(!report.platforms.ios.screenshot);
    if (failure === 'reverse-collision') assert.ok(!io.calls.some(c=>c.includes('--remove')));
  });
}
test('real command adapter captures stdout, reports failure and stops its timed-out child', async t => {
  const directory=fs.mkdtempSync(path.join(os.tmpdir(),'expo-command-test-'));
  t.after(()=>fs.rmSync(directory,{recursive:true,force:true}));
  const io=new Commands(directory);
  assert.equal((await io.run(process.execPath,['-e','process.stdout.write("ok")'])).toString(),'ok');
  assert.equal(fs.readFileSync(path.join(directory,'1-node.log'),'utf8'),'ok');
  await assert.rejects(io.run(process.execPath,['-e','process.exit(3)']),/failed/);
  await assert.rejects(io.run(process.execPath,['-e','setInterval(()=>{},1000)'],{timeout:100}),/timed out/);
  assert.equal(io.active.size,0);
});

test('cold Android boots only the requested AVD on an explicitly allocated unused port', async t => {
  const {io,runner}=await fixture(t,'cold-emulator');
  assert.equal(await runner.run(),0);
  assert.ok(io.calls.some(c=>c[0]==='emulator'&&c.includes('-avd')&&c.includes('Dev_Machine_API_36')&&c.includes('5556')));
  assert.equal(runner.report.platforms.android.device.serial,'emulator-5556');
});
test('readiness HTTP transport enforces the current run token', async t => {
  const {directory,io}=await fixture(t);
  const runner=new SmokeCheck(options([]),io,directory);
  try {
    const port=await runner.startReadiness();
    assert.equal((await fetch(`http://127.0.0.1:${port}/ready?token=wrong&platform=ios`)).status,404);
    assert.equal(runner.ready.size,0);
    assert.equal((await fetch(`http://127.0.0.1:${port}/ready?token=${runner.token}&platform=ios`)).status,200);
    assert.ok(runner.ready.has('ios'));
  } finally { await runner.cleanup(); }
});
