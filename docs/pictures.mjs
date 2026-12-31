// Drives a Chrome without a window for docs/pictures.sh: node pictures.mjs FOLDER EDITOR EDITOR-WITH-PAGES EDITOR-OF-THE-FESTIVAL DEMOS
import { spawn } from 'node:child_process';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const [folder, plain, pages, festival, demos] = process.argv.slice(2);
const chrome = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const wait = ms => new Promise(done => setTimeout(done, ms));

// Each has a name, a page, its height, what is done on it first (a script, or a place to click), its width, and how long it
// takes to start.
const set = (selector, text) => `{
  const field = document.querySelector(${JSON.stringify(selector)});
  field.focus();
  field.value = ${JSON.stringify(text)};
  field.dispatchEvent(new Event('input', { bubbles: true }));
}`;
const press = text => `[...document.querySelectorAll('button')].find(b => b.textContent.trim() === ${JSON.stringify(text)} && b.offsetParent).click()`;
const pictures = [
  ['node', `${plain}/node?path=site.shop`, 590],
  ['preview', `${plain}/node?path=kinds.web.port`, 640, [set('[aria-label="Value of kinds.web.port"]', '8080'), press('Preview')]],
  ['template', `${plain}/template?name=header`, 560, [set('textarea', '# Made by xfg. Edit the model instead.\n# Runs at $(site.host)\n')]],
  ['file', `${plain}/file?name=nginx%2Fshop.conf`, 620, [`[...document.querySelectorAll('pre *')].filter(x => x.textContent.trim() === '80').pop().click()`]],
  ['picture', `${pages}/file?name=sites.svg`, 540],
  ['markdown', `${pages}/file?name=README.md`, 540],
  ['pages', `${pages}/`, 430],
  ['festival', `${festival}/ui?view=ui.days.inside.concerts&item=days.friday.concerts.A`, 940],
  ['form', `${pages}/ui?view=ui.sites&item=site.shop`, 640],
  ['demo-drums', `${demos}/drums/`, 480, [], 400],
  ['demo-recept', `${demos}/recept/`, 480, [], 400, 6000],
  ['demo-astros', `${demos}/astros/`, 480, [{ x: 300, y: 440 }], 400, 6000],
];

const profile = mkdtempSync(join(tmpdir(), 'xfg-pictures-'));
const browser = spawn(chrome, ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', '--hide-scrollbars', 'about:blank']);
const address = await new Promise((done, failed) => {
  let told = '';
  browser.stderr.on('data', data => {
    told += data;
    const found = told.match(/ws:\/\/[^/]*/);
    if (found) done(found[0].replace('ws:', 'http:'));
  });
  browser.on('exit', () => failed(new Error(`Chrome stopped: ${told}`)));
});
try {
  const tab = (await (await fetch(`${address}/json`)).json()).find(x => x.type === 'page');
  const socket = new WebSocket(tab.webSocketDebuggerUrl);
  await new Promise(done => socket.addEventListener('open', done));
  const waiting = new Map();
  let last = 0;
  socket.addEventListener('message', event => {
    const told = JSON.parse(event.data);
    waiting.get(told.id)?.(told);
  });
  const ask = async (method, params = {}) => {
    const id = ++last;
    const told = await new Promise(done => {
      waiting.set(id, done);
      socket.send(JSON.stringify({ id, method, params }));
    });
    const wrong = told.error?.message ?? told.result?.exceptionDetails?.exception?.description;
    if (wrong) throw new Error(`${method}: ${wrong}`);
    return told.result;
  };
  for (const [name, page, height, steps = [], width = 1080, start = 700] of pictures) {
    for (const look of ['light', 'dark']) {
      await ask('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 1.5, mobile: false });
      await ask('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: look }] });
      await ask('Page.navigate', { url: page });
      await wait(start);
      for (const step of steps) {
        if (step.x) {
          for (const type of ['mousePressed', 'mouseReleased']) await ask('Input.dispatchMouseEvent', { type, ...step, button: 'left', clickCount: 1 });
        } else {
          await ask('Runtime.evaluate', { expression: step });
        }
        await wait(900);
      }
      const { data } = await ask('Page.captureScreenshot', { format: 'png' });
      writeFileSync(join(folder, `${name}-${look}.png`), Buffer.from(data, 'base64'));
      // What was typed is not to be asked about.
      await ask('Page.navigate', { url: 'about:blank' });
    }
    console.log(name);
  }
  socket.close();
} finally {
  browser.removeAllListeners('exit');
  browser.kill();
  await wait(300);
  rmSync(profile, { recursive: true, force: true, maxRetries: 5 });
}
