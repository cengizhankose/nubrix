import { spawn, spawnSync } from 'node:child_process';
import { mkdtempSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync, existsSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve, basename } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const FFMPEG = '/opt/homebrew/bin/ffmpeg';
const HERE = dirname(fileURLToPath(import.meta.url));
const MOTION = join(HERE, 'motion');
const IMAGES = resolve(HERE, '..');
const VIDEOS = resolve(HERE, '..', '..', 'videos');
const GIF_FPS = Number(process.env.GIF_FPS || 20);
const GIF_WIDTH = Number(process.env.GIF_WIDTH || 1280);
const CRF = String(process.env.CRF || 20);

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function fail(msg) {
  throw new Error(msg);
}

class Cdp {
  constructor(url) {
    this.id = 0;
    this.pending = new Map();
    this.listeners = [];
    this.ws = new WebSocket(url);
    this.ready = new Promise((res, rej) => {
      this.ws.addEventListener('open', res);
      this.ws.addEventListener('error', () => rej(new Error('DevTools connection failed')));
    });
    this.ws.addEventListener('message', (ev) => {
      const msg = JSON.parse(ev.data);
      if (msg.id && this.pending.has(msg.id)) {
        const { res, rej } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        if (msg.error) rej(new Error(`${msg.error.message}`)); else res(msg.result);
      } else if (msg.method) {
        this.listeners.slice().forEach((l) => l(msg));
      }
    });
  }
  send(method, params = {}) {
    const id = ++this.id;
    return new Promise((res, rej) => {
      this.pending.set(id, { res, rej });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }
  waitEvent(method, timeoutMs = 20000) {
    return new Promise((res, rej) => {
      const timer = setTimeout(() => rej(new Error(`Timed out waiting for ${method}`)), timeoutMs);
      const l = (msg) => {
        if (msg.method === method) {
          clearTimeout(timer);
          this.listeners = this.listeners.filter((x) => x !== l);
          res(msg.params);
        }
      };
      this.listeners.push(l);
    });
  }
  close() { try { this.ws.close(); } catch {} }
}

async function launchChrome() {
  if (!existsSync(CHROME)) fail(`Google Chrome not found at: ${CHROME}`);
  const profile = mkdtempSync(join(tmpdir(), 'nubrix-chrome-'));
  const proc = spawn(CHROME, [
    '--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`,
    '--hide-scrollbars', '--no-first-run', '--no-default-browser-check', '--disable-gpu',
    '--force-device-scale-factor=1', 'about:blank'
  ], { stdio: 'ignore' });
  let exited = false;
  proc.on('exit', () => { exited = true; });
  const portFile = join(profile, 'DevToolsActivePort');
  let port = null;
  for (let i = 0; i < 200; i++) {
    if (exited) fail('Chrome exited before the DevTools port was ready');
    if (existsSync(portFile)) {
      const first = readFileSync(portFile, 'utf8').split('\n')[0].trim();
      if (first) { port = Number(first); break; }
    }
    await sleep(100);
  }
  if (!port) fail('Chrome did not publish DevToolsActivePort');
  return { proc, profile, port };
}

async function pageSocket(port) {
  for (let i = 0; i < 50; i++) {
    try {
      const list = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
      const page = list.find((t) => t.type === 'page');
      if (page) return page.webSocketDebuggerUrl;
    } catch {}
    await sleep(100);
  }
  fail('No Chrome page target found');
}

async function captureFrames(cdp, dir, fps, duration, width, height) {
  mkdirSync(dir, { recursive: true });
  const total = Math.round(duration * fps);
  for (let i = 0; i < total; i++) {
    const t = i / fps;
    const r = await cdp.send('Runtime.evaluate', { expression: `window.SCENE.render(${t}); 0`, returnByValue: true });
    if (r.exceptionDetails) fail(`SCENE.render(${t}) threw: ${r.exceptionDetails.exception?.description || r.exceptionDetails.text}`);
    const shot = await cdp.send('Page.captureScreenshot', { format: 'png', fromSurface: true, clip: { x: 0, y: 0, width, height, scale: 1 } });
    writeFileSync(join(dir, `${String(i).padStart(5, '0')}.png`), Buffer.from(shot.data, 'base64'));
  }
  return total;
}

function ffmpeg(args, label) {
  const r = spawnSync(FFMPEG, ['-hide_banner', '-loglevel', 'error', '-y', ...args], { encoding: 'utf8' });
  if (r.status !== 0) fail(`ffmpeg failed (${label}): ${r.stderr || r.error}`);
}

async function renderScene(cdp, scene) {
  const file = join(MOTION, `${scene}.html`);
  if (!existsSync(file)) fail(`No such scene: ${file}`);
  await cdp.send('Page.enable');
  const loaded = cdp.waitEvent('Page.loadEventFired');
  await cdp.send('Page.navigate', { url: pathToFileURL(file).href });
  await loaded;
  await cdp.send('Runtime.evaluate', { expression: 'document.fonts.ready.then(() => 0)', awaitPromise: true });
  const info = await cdp.send('Runtime.evaluate', {
    expression: 'JSON.stringify(window.SCENE ? { width: SCENE.width, height: SCENE.height, duration: SCENE.duration, fps: SCENE.fps } : null)',
    returnByValue: true
  });
  const meta = JSON.parse(info.result.value || 'null');
  if (!meta) fail(`${scene}.html does not define window.SCENE`);
  await cdp.send('Emulation.setDeviceMetricsOverride', { width: meta.width, height: meta.height, deviceScaleFactor: 1, mobile: false });
  await cdp.send('Runtime.evaluate', { expression: 'window.SCENE.render(0); 0' });

  const work = mkdtempSync(join(tmpdir(), `nubrix-frames-${scene}-`));
  try {
    const mp4Dir = join(work, 'mp4');
    const gifDir = join(work, 'gif');
    const mp4Fps = meta.fps || 30;
    const n1 = await captureFrames(cdp, mp4Dir, mp4Fps, meta.duration, meta.width, meta.height);
    const n2 = await captureFrames(cdp, gifDir, GIF_FPS, meta.duration, meta.width, meta.height);
    mkdirSync(VIDEOS, { recursive: true });
    const mp4 = join(VIDEOS, `${scene}.mp4`);
    const gif = join(IMAGES, `${scene}.gif`);
    const mp4Width = meta.width % 2 ? meta.width - 1 : meta.width;
    ffmpeg(['-framerate', String(mp4Fps), '-i', join(mp4Dir, '%05d.png'),
      '-vf', `scale=${mp4Width}:-2:flags=lanczos,format=yuv420p`,
      '-c:v', 'libx264', '-preset', 'slow', '-crf', CRF, '-r', String(mp4Fps), '-movflags', '+faststart', mp4], 'mp4');
    ffmpeg(['-framerate', String(GIF_FPS), '-i', join(gifDir, '%05d.png'),
      '-vf', `scale=${GIF_WIDTH}:-1:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=${process.env.GIF_DITHER || 'bayer:bayer_scale=5'}:diff_mode=rectangle`,
      '-loop', '0', gif], 'gif');
    console.log(`${scene}: ${n1} frames @${mp4Fps}fps -> ${mp4} (${statSync(mp4).size} bytes), ${n2} frames @${GIF_FPS}fps -> ${gif} (${statSync(gif).size} bytes)`);
  } finally {
    rmSync(work, { recursive: true, force: true });
  }
}

async function main() {
  if (!existsSync(FFMPEG)) fail(`ffmpeg not found at: ${FFMPEG}`);
  let scenes = process.argv.slice(2).map((s) => basename(s, '.html'));
  if (scenes.length === 0) {
    scenes = readdirSync(MOTION).filter((f) => f.endsWith('.html')).map((f) => basename(f, '.html')).sort();
  }
  if (scenes.length === 0) fail(`No scenes in ${MOTION}`);

  const chrome = await launchChrome();
  let cdp;
  try {
    cdp = new Cdp(await pageSocket(chrome.port));
    await cdp.ready;
    for (const scene of scenes) await renderScene(cdp, scene);
  } finally {
    if (cdp) cdp.close();
    chrome.proc.kill('SIGKILL');
    rmSync(chrome.profile, { recursive: true, force: true });
  }
}

main().then(() => process.exit(0), (err) => {
  console.error(`render-motion: ${err.message}`);
  process.exit(1);
});
