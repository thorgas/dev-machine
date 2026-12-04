#!/usr/bin/env node
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const net = require('node:net');
const http = require('node:http');
const crypto = require('node:crypto');
const { createRequire } = require('node:module');
const { spawn } = require('node:child_process');

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
function options(argv) {
  const result = { iosDevice: 'Dev Machine iPhone', androidAvd: 'Dev_Machine_API_36' };
  const keys = { '--ios-device': 'iosDevice', '--android-avd': 'androidAvd', '--output': 'output' };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--help') return { help: true };
    const key = keys[argv[i]];
    if (!key || !argv[i + 1] || argv[i + 1].startsWith('--')) throw Error(`Invalid option: ${argv[i]}`);
    result[key] = argv[++i];
  }
  return result;
}
function pickIOS(inventory, target) {
  const devices = Object.entries(inventory.devices).filter(([r]) => r.includes('.iOS-'))
    .flatMap(([, devices]) => devices).filter(d => d.isAvailable);
  const matches = devices.filter(d => d.udid === target || d.name === target);
  if (matches.length !== 1) throw Error(`Expected one available iOS simulator matching '${target}'; found ${matches.length}. Use --ios-device UDID.`);
  return matches[0];
}
function smokeApp(port, token) {
  return `import React, { useEffect, useState } from 'react';
import { Platform, Text, View } from 'react-native';
export default function App() {
  const [laidOut, setLaidOut] = useState(false);
  useEffect(() => {
    if (!laidOut) return;
    let alive = true, timer;
    const ready = async () => {
      try {
        const response = await fetch('http://127.0.0.1:${port}/ready?token=${token}&platform=' + Platform.OS);
        if (!response.ok) throw new Error('Readiness was rejected');
      } catch { if (alive) timer = setTimeout(ready, 1000); }
    };
    ready();
    return () => { alive = false; clearTimeout(timer); };
  }, [laidOut]);
  return <View onLayout={() => setLaidOut(true)} style={{flex:1,backgroundColor:'#fff',alignItems:'center',justifyContent:'center'}}>
    <Text style={{fontSize:24,color:'#111'}}>Workstation smoke ready</Text>
    <Text style={{fontSize:18,color:'#111'}}>{Platform.OS}</Text>
  </View>;
}
`;
}
function validPNG(data) {
  return Buffer.isBuffer(data) && data.subarray(0, 8).equals(Buffer.from([137,80,78,71,13,10,26,10]));
}
function acceptReady(url, token, ready) {
  let request;
  try { request = new URL(url, 'http://127.0.0.1'); } catch { return false; }
  const platform = request.searchParams.get('platform');
  if (request.pathname !== '/ready' || request.searchParams.get('token') !== token || !['ios', 'android'].includes(platform)) return false;
  ready.add(platform);
  return true;
}
async function freePort(preferred) {
  return new Promise((resolve, reject) => {
    const server = net.createServer();
    server.once('error', reject);
    server.listen(preferred || 0, '127.0.0.1', () => {
      const port = server.address().port;
      server.close(() => resolve(port));
    });
  });
}
async function emulatorPort() {
  for (let port = 5554; port < 5682; port += 2) {
    try { await freePort(port); await freePort(port + 1); return port; } catch {}
  }
  throw Error('No unused Android emulator port pair available.');
}
class Commands {
  constructor(directory) { this.directory = directory; this.sequence = 0; this.active = new Set(); }
  launch(command, args, settings = {}) {
    const log = path.join(this.directory, `${++this.sequence}-${path.basename(command)}.log`);
    console.log(`$ ${[command, ...args].join(' ')}\n  log: ${log}`);
    const fd = fs.openSync(log, 'a');
    let child;
    try {
      child = spawn(command, args, { cwd: settings.cwd, env: { ...process.env, CI: '1', EXPO_NO_TELEMETRY: '1', EXPO_NO_DEV_MENU: '1', ...settings.env }, detached: true, stdio: ['ignore', settings.capture ? 'pipe' : fd, fd] });
    } finally { fs.closeSync(fd); }
    this.active.add(child);
    const output = [];
    let bytes = 0;
    if (settings.capture) child.stdout.on('data', data => {
      if (settings.collect !== false) output.push(data); bytes += data.length;
      if (settings.recordStdout !== false) fs.appendFileSync(log, data);
      if (settings.stream) process.stdout.write(data);
      if (settings.collect !== false && bytes > 24 * 1024 * 1024) this.stop(child);
    });
    child.completion = new Promise((resolve, reject) => {
      child.once('error', error => { this.active.delete(child); reject(error); });
      child.once('exit', (code, signal) => {
        this.active.delete(child);
        if (code === 0) resolve(Buffer.concat(output));
        else reject(Error(`${command} failed (${signal || code}); see ${log}`));
      });
    });
    // Long-lived children can exit before the caller starts awaiting completion.
    child.completion.catch(() => {});
    return child;
  }
  async stop(child) {
    if (!child || child.exitCode !== null || child.signalCode || !child.pid) return;
    try { process.kill(-child.pid, 'SIGTERM'); } catch {}
    let timer;
    try {
      await Promise.race([child.completion.catch(() => {}), new Promise(resolve => { timer = setTimeout(resolve, 5000); })]);
    } finally { clearTimeout(timer); }
    if (child.exitCode === null && !child.signalCode) { try { process.kill(-child.pid, 'SIGKILL'); } catch {} }
  }
  async stopChildren(except) {
    await Promise.all([...this.active].filter(child => child !== except).map(child => this.stop(child)));
  }
  async run(command, args, settings = {}) {
    const child = this.launch(command, args, { ...settings, capture: true });
    let timer;
    try {
      return await Promise.race([
        child.completion,
        new Promise((_, reject) => { timer = setTimeout(() => reject(Error(`${command} timed out`)), settings.timeout || 120000); }),
      ]);
    } catch (error) {
      await this.stop(child);
      if (settings.allowFailure) return Buffer.alloc(0);
      throw error;
    } finally { clearTimeout(timer); }
  }
}
class SmokeCheck {
  constructor(opts, io, directory) {
    this.opts = opts;
    this.directory = directory;
    this.io = io;
    this.project = path.join(directory, 'app');
    this.token = crypto.randomBytes(16).toString('hex');
    this.bundle = `dev.workstation.smoke.r${this.token}`;
    this.ready = new Set();
    this.report = { status: 'running', startedAt: new Date().toISOString(), directory, platforms: {} };
  }
  writeReport() { fs.writeFileSync(path.join(this.directory, 'report.json'), JSON.stringify(this.report, null, 2)); }
  async text(command, args, settings) { return (await this.io.run(command, args, settings)).toString().trim(); }
  async waitFor(label, predicate, timeout = 180000) {
    const deadline = Date.now() + timeout;
    while (Date.now() < deadline) {
      if (await predicate()) return;
      if (this.metro && (this.metro.exitCode !== null || this.metro.signalCode)) throw Error('Smoke Metro exited unexpectedly; inspect its log.');
      if (this.emulator && (this.emulator.exitCode !== null || this.emulator.signalCode)) throw Error('Smoke Android emulator exited unexpectedly; inspect its log.');
      await sleep(1000);
    }
    throw Error(`Timed out waiting for ${label}`);
  }
  async startReadiness() {
    this.server = http.createServer((req, res) => {
      const ok = acceptReady(req.url, this.token, this.ready);
      res.writeHead(ok ? 200 : 404); res.end(ok ? 'ready' : 'unknown run');
    });
    await new Promise((resolve, reject) => { this.server.once('error', reject); this.server.listen(0, '127.0.0.1', resolve); });
    return this.server.address().port;
  }
  async preflight() {
    if (process.platform !== 'darwin') throw Error('This iOS + Android workstation check requires macOS.');
    const [major, minor] = process.versions.node.split('.').map(Number);
    if (major < 22 || (major === 22 && minor < 13)) throw Error('Current Expo SDK 58 requires Node >=22.13; use the core Node 24 setup.');
    const storage = fs.statfsSync(this.directory);
    this.report.requirements = {
      node: process.versions.node, architecture: process.arch,
      memoryGiB: +(os.totalmem() / 1024 ** 3).toFixed(1),
      freeDiskGiB: +(Number(storage.bavail) * Number(storage.bsize) / 1024 ** 3).toFixed(1),
      accounts: 'No Apple/Expo/Google account is required for this already-provisioned local simulator/emulator smoke check. Apple download authentication may be required during setup; see docs/requirements.md.',
    };
    for (const [command, args] of [['npm',['--version']], ['npx',['--version']], ['java',['-version']], ['pod',['--version']], ['xcodebuild',['-version']], ['xcodebuild',['-checkFirstLaunchStatus']], ['emulator',['-accel-check']], ['adb',['version']], ['emulator',['-list-avds']]]) {
      await this.io.run(command, args);
    }
    this.iosDevice = pickIOS(JSON.parse(await this.text('xcrun', ['simctl','list','devices','available','--json'])), this.opts.iosDevice);
    const avds = (await this.text('emulator', ['-list-avds'])).split(/\r?\n/);
    if (!avds.includes(this.opts.androidAvd)) throw Error(`Missing Android AVD '${this.opts.androidAvd}'. Run ./setup apply mobile first.`);
  }
  resolveCLI() {
    const requireApp = createRequire(path.join(this.project, 'package.json'));
    const manifest = requireApp.resolve('expo/package.json');
    const cli = path.join(path.dirname(manifest), 'bin', 'cli');
    if (!fs.existsSync(cli)) throw Error('The fresh project has no installed Expo CLI. Check npm installation logs.');
    return cli;
  }
  async scaffold() {
    await this.io.run('npx', ['--yes','create-expo-app@latest', this.project, '--template','blank','--yes'], { cwd: this.directory, timeout: 900000, stream: true, collect: false });
    const file = path.join(this.project, 'app.json');
    const config = JSON.parse(fs.readFileSync(file, 'utf8'));
    config.expo.name = 'Workstation Smoke';
    config.expo.ios = { ...config.expo.ios, bundleIdentifier: this.bundle };
    const info = config.expo.ios.infoPlist || {};
    config.expo.ios.infoPlist = { ...info, NSAppTransportSecurity: { ...info.NSAppTransportSecurity, NSAllowsLocalNetworking: true } };
    config.expo.android = { ...config.expo.android, package: this.bundle };
    fs.writeFileSync(file, JSON.stringify(config, null, 2));
    this.cli = this.resolveCLI();
    this.report.expoSDK = JSON.parse(fs.readFileSync(path.join(this.project, 'package.json'), 'utf8')).dependencies?.expo;
    this.report.expoCLI = await this.text(process.execPath, [this.cli,'--version'], { cwd: this.project });
    if (!/\d+\.\d+\.\d+/.test(this.report.expoCLI)) throw Error('Expo CLI version check returned no version.');
  }
  async startMetro() {
    this.metroPort = await freePort();
    this.metro = this.io.launch(process.execPath, [this.cli,'start','--localhost','--port', String(this.metroPort)], { cwd: this.project });
    await this.waitFor('owned Metro server', async () => {
      try {
        const response = await fetch(`http://127.0.0.1:${this.metroPort}/status`, { signal: AbortSignal.timeout(2000) });
        return response.ok && (await response.text()).includes('packager-status:running');
      } catch { return false; }
    });
  }
  async allocateEmulatorPort() { return emulatorPort(); }
  async androidSerial() {
    const listed = await this.text('adb', ['devices']);
    for (const line of listed.split(/\r?\n/)) {
      const match = /^(emulator-\d+)\s+device$/.exec(line.trim());
      if (!match) continue;
      const name = await this.text('adb', ['-s',match[1],'emu','avd','name']);
      if (name.split(/\r?\n/)[0] === this.opts.androidAvd) return match[1];
    }
    const port = await this.allocateEmulatorPort();
    this.emulator = this.io.launch('emulator', ['-avd',this.opts.androidAvd,'-port',String(port),'-no-snapshot-save','-no-boot-anim']);
    this.emulator.unref();
    return `emulator-${port}`;
  }
  async platform(name, action) {
    const result = this.report.platforms[name] = { status: 'running', startedAt: new Date().toISOString() };
    this.writeReport();
    try {
      await action(result);
      result.status = 'passed';
      console.log(`PASS ${name}: Expo build, native launch, React Native layout callback, screenshot`);
    } catch (error) {
      result.status = 'failed'; result.error = error.message;
      console.error(`FAIL ${name}: ${error.message}`);
    }
    result.finishedAt = new Date().toISOString();
    this.writeReport();
  }
  async afterLayout() { await sleep(500); }
  async ios(result) {
    const udid = this.iosDevice.udid;
    result.device = { name: this.iosDevice.name, udid };
    if (this.iosDevice.state !== 'Booted') await this.io.run('xcrun', ['simctl','boot',udid]);
    await this.io.run('xcrun', ['simctl','bootstatus',udid,'-b'], { timeout: 300000 });
    await this.io.run(process.execPath, [this.cli,'run:ios','--device',udid,'--port',String(this.metroPort)], { cwd: this.project, timeout: 2700000, stream: true, collect: false });
    await this.io.run('xcrun', ['simctl','terminate',udid,this.bundle], { allowFailure: true });
    // The Debug binary probes the compiled default Metro port (8081); point RCTBundleURLProvider at our Metro.
    await this.io.run('xcrun', ['simctl','spawn',udid,'defaults','write',this.bundle,'RCT_jsLocation','-string',`localhost:${this.metroPort}`]);
    this.ready.delete('ios');
    result.launch = await this.text('xcrun', ['simctl','launch',udid,this.bundle]);
    await this.waitFor('iOS app view layout', () => this.ready.has('ios'));
    result.mountedAt = new Date().toISOString();
    await this.afterLayout();
    result.screenshot = path.join(this.directory, 'ios.png');
    await this.io.run('xcrun', ['simctl','io',udid,'screenshot',result.screenshot]);
    if (!validPNG(fs.readFileSync(result.screenshot))) throw Error('iOS screenshot is not a PNG.');
  }
  async android(result) {
    this.serial = await this.androidSerial();
    result.device = { avd: this.opts.androidAvd, serial: this.serial };
    await this.waitFor('Android emulator boot', async () => {
      return await this.text('adb', ['-s',this.serial,'shell','getprop','sys.boot_completed'], { timeout: 10000, allowFailure: true }) === '1';
    }, 300000);
    this.reversePorts = [];
    const existingReverse = await this.text('adb', ['-s',this.serial,'reverse','--list']);
    const ports = [this.metroPort, this.callbackPort];
    for (const port of ports) {
      if (existingReverse.split(/\s+/).includes(`tcp:${port}`)) throw Error(`ADB reverse port ${port} is already mapped; rerun to allocate fresh ports.`);
    }
    for (const port of ports) {
      await this.io.run('adb', ['-s',this.serial,'reverse',`tcp:${port}`,`tcp:${port}`]);
      this.reversePorts.push(port);
    }
    await this.io.run(process.execPath, [this.cli,'run:android','--device',this.serial,'--port',String(this.metroPort)], { cwd: this.project, timeout: 2700000, stream: true, collect: false });
    await this.io.run('adb', ['-s',this.serial,'shell','am','force-stop',this.bundle]);
    this.ready.delete('android');
    await this.io.run('adb', ['-s',this.serial,'shell','am','start','-W','-n',`${this.bundle}/.MainActivity`]);
    await this.waitFor('Android app view layout', () => this.ready.has('android'));
    result.pid = await this.text('adb', ['-s',this.serial,'shell','pidof',this.bundle]);
    if (!result.pid) throw Error('Android app process is missing after layout.');
    result.mountedAt = new Date().toISOString();
    await this.afterLayout();
    const png = await this.io.run('adb', ['-s',this.serial,'exec-out','screencap','-p'], { recordStdout: false });
    if (!validPNG(png)) throw Error('Android screenshot is not a PNG.');
    result.screenshot = path.join(this.directory, 'android.png');
    fs.writeFileSync(result.screenshot, png);
  }
  async cleanup() {
    if (!this.cleanupPromise) this.cleanupPromise = this.cleanupOwnedResources();
    return this.cleanupPromise;
  }
  async cleanupOwnedResources() {
    await this.io.stop(this.metro);
    if (this.io.stopChildren) await this.io.stopChildren(this.emulator);
    for (const port of this.reversePorts || []) {
      await this.io.run('adb', ['-s',this.serial,'reverse','--remove',`tcp:${port}`], { timeout: 10000, allowFailure: true });
    }
    if (this.server) { this.server.closeAllConnections(); await new Promise(resolve => this.server.close(resolve)); }
  }
  async run() {
    this.writeReport();
    try {
      await this.preflight();
      await this.scaffold();
      this.callbackPort = await this.startReadiness();
      fs.writeFileSync(path.join(this.project, 'App.js'), smokeApp(this.callbackPort, this.token));
      await this.startMetro();
      this.report.network = { metroPort: this.metroPort, callbackPort: this.callbackPort, host: '127.0.0.1' };
      await this.platform('ios', r => this.ios(r));
      await this.platform('android', r => this.android(r));
      this.report.status = ['ios','android'].every(p => this.report.platforms[p]?.status === 'passed') ? 'passed' : 'failed';
    } catch (error) {
      this.report.status = 'failed'; this.report.error = error.message;
      console.error(error.message);
    } finally {
      try { await this.cleanup(); } catch (error) { this.report.status = 'failed'; this.report.cleanupError = error.message; }
      this.report.finishedAt = new Date().toISOString();
      this.report.deviceCleanup = 'This check does not shut down devices or uninstall smoke apps.';
      this.report.bundleIdentifier = this.bundle;
      this.writeReport();
    }
    console.log(`Smoke check ${this.report.status}. Evidence: ${this.directory}`);
    return this.report.status === 'passed' ? 0 : 1;
  }
}
async function main(argv) {
  const opts = options(argv);
  if (opts.help) {
    console.log('Usage: ./setup check expo [--ios-device UDID|NAME] [--android-avd NAME] [--output NEW_DIRECTORY]\nCreates a fresh app, verifies project-local Expo CLI, builds/launches both platforms, and saves logs/screenshots/report.');
    return 0;
  }
  let directory;
  if (opts.output) {
    directory = path.resolve(opts.output);
    fs.mkdirSync(directory); // Refuse to overwrite any existing directory.
  } else {
    const base = path.join(os.homedir(), 'Library','Caches','dev-machine');
    fs.mkdirSync(base, { recursive: true });
    directory = fs.mkdtempSync(path.join(base, 'expo-smoke-'));
  }
  console.log(`Fresh Expo smoke check. Builds and downloads may take time. Artifacts retained: ${directory}`);
  const runner = new SmokeCheck(opts, new Commands(directory), directory);
  let interrupted = false;
  const interrupt = async () => {
    if (interrupted) return;
    interrupted = true;
    runner.report.status = 'failed'; runner.report.error = 'Interrupted'; runner.writeReport();
    await runner.cleanup(); process.exit(130);
  };
  process.once('SIGINT', interrupt); process.once('SIGTERM', interrupt);
  return runner.run();
}
module.exports = { options, pickIOS, smokeApp, validPNG, acceptReady, Commands, SmokeCheck, main };
if (require.main === module) main(process.argv.slice(2)).then(code => { process.exitCode = code; }).catch(error => { console.error(error.message); process.exitCode = 1; });
