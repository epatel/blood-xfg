"use strict";
const SONG = {
  "name": "The \"Kvarn\" 16 & Grandma's $9 beats",
  "motto": "Sixteen steps.\nNo waiting.",
  "tempo": 112,
  "swing": 0.16,
  "volume": 0.8,
  "rate": 22050,
  "loop": true,
  "kit": "Studio",
  "sounds": [
    {"name": "kick", "label": "Kick", "color": "#c8553d", "pan": 0, "decay": 0.3, "gain": 0.8, "bus": 1, "stops": [], "pitch": 48, "drop": 3.5, "partials": [[2, 0.15]], "tags": ["deep"]},
    {"name": "snare", "label": "Snare", "color": "#e0a030", "pan": -0.1, "decay": 0.22, "gain": 0.8, "bus": 1, "stops": [], "bright": 0.5, "tags": ["bright", "short"]},
    {"name": "closed", "label": "Closed hat", "color": "#4f7f8c", "pan": 0.4, "decay": 0.06, "gain": 0.35, "bus": 2, "stops": [3], "bright": 1, "tags": ["bright", "short"]},
    {"name": "open", "label": "Open hat", "color": "#7fb2bd", "pan": 0.4, "decay": 0.6, "gain": 0.3, "bus": 2, "stops": [], "bright": 1, "tags": ["bright"]},
    {"name": "tom", "label": "Tom", "color": "#8a5a83", "pan": -0.5, "decay": 0.3, "gain": 0.6, "bus": 1, "stops": [], "pitch": 110, "drop": 1, "partials": [], "tags": []},
    {"name": "bass", "label": "Bass", "color": "#3f6b4f", "pan": 0, "decay": 0.6, "gain": 0.7, "bus": 3, "stops": [], "drop": 0, "partials": [[2, 0.35], [3, 0.15]], "tags": ["deep"]}
  ],
  "order": [2, 1, 3, 0],
  "buses": [
    {"name": "master", "drive": 1, "gain": 0.9, "into": -1},
    {"name": "drums", "drive": 1.5, "gain": 1, "into": 0},
    {"name": "metal", "drive": 1, "gain": 0.8, "into": 1},
    {"name": "bass", "drive": 1.5, "gain": 0.7, "into": 0}
  ],
  "patterns": {
    "beat": {"title": "The beat", "rows": ["x-----x-x-------", "----x-------x---", "x-x-x-x-x-x-x---", "--------------x-", "----------------", "x--x--x-x-xx--x-"], "notes": {"bass": [{"note": "E1", "midi": 28}, null, null, {"note": "E1", "midi": 28}, null, null, {"note": "G1", "midi": 31}, null, {"note": "E1", "midi": 28}, null, {"note": "D2", "midi": 38}, {"note": "B1", "midi": 35}, null, null, {"note": "A1", "midi": 33}, null]}},
    "fill": {"title": "The fill", "rows": ["x-----x-x-------", "----x----x--xx-x", "x-x-x-x-x-x-x---", "--------------x-", "----------xx--x-", "x-----x-x-x-x-x-"], "notes": {"bass": [{"note": "E1", "midi": 28}, null, null, null, null, null, {"note": "G1", "midi": 31}, null, {"note": "A1", "midi": 33}, null, {"note": "B1", "midi": 35}, null, {"note": "D2", "midi": 38}, null, {"note": "F#1", "midi": 30}, null]}}
  },
  "parts": [["beat", 2], ["fill", 1], ["beat", 1]]
}
;

const at = (step) => Math.floor((step + (step % 2) * SONG.swing) * 15 / SONG.tempo * SONG.rate);

function play(sound, note, [left, right], from, to) {
    let seed = 1, low = 0;
    const dark = 1 - sound.bright;
    const pitch = note ? 440 * 2 ** ((note.midi - 69) / 12) : sound.pitch;
    for (let i = from; i < to; i++) {
        const x = (i - from) / SONG.rate;
        let v;
        if (sound.partials) {
            const turn = 2 * Math.PI * pitch * (x + sound.drop * (1 - Math.exp(-30 * x)) / 30);
            v = Math.sin(turn);
            for (const [ratio, level] of sound.partials) v += level * Math.sin(turn * ratio);
        } else {
            seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
            const noise = seed / 2147483648 - 1;
            low += dark * (noise - low);
            v = noise - dark * 0.5 * noise + low * 0.5;
        }
        v *= sound.gain * Math.exp(-5 * x / sound.decay);
        left[i] += v * (1 - Math.max(sound.pan, 0));
        right[i] += v * (1 + Math.min(sound.pan, 0));
    }
}

/** The left and right side of the whole song, from -1 to 1. */
function render() {
    const bars = SONG.parts.flatMap(([name, times]) => Array(times).fill(SONG.patterns[name]));
    const steps = bars.length * 16, length = at(steps) + SONG.rate;
    const starts = (sound, step) => bars[Math.floor(step / 16)].rows[sound][step % 16] === "x";
    const tracks = SONG.buses.map(() => [new Float64Array(length), new Float64Array(length)]);
    SONG.sounds.forEach((sound, s) => {
        for (let step = 0; step < steps; step++) {
            if (!starts(s, step)) continue;
            let end = Math.min(length, at(step) + Math.floor(sound.decay * 2 * SONG.rate));
            for (let later = step + 1; later < steps; later++)
                if (SONG.sounds.some((other, o) => (o === s || other.stops.includes(s)) && starts(o, later))) end = Math.min(end, at(later));
            const notes = bars[Math.floor(step / 16)].notes[sound.name];
            play(sound, notes && notes[step % 16], tracks[sound.bus], at(step), end);
        }
    });
    let out;
    for (const n of SONG.order) {
        const bus = SONG.buses[n];
        const done = tracks[n].map((side) => side.map((v) => Math.tanh(v * bus.drive) * bus.gain));
        if (bus.into < 0) out = done.map((side) => side.map((v) => v * SONG.volume));
        else done.forEach((side, k) => side.forEach((v, i) => { tracks[bus.into][k][i] += v; }));
    }
    return { left: out[0], right: out[1], bars: bars.length };
}

if (typeof document !== "undefined") {
    const button = document.getElementById("play");
    const sheets = [...document.querySelectorAll("section")].flatMap((s) => Array(Number(s.dataset.bars)).fill(s));
    let context, source, began;
    const mark = (step) => {
        document.querySelectorAll(".now").forEach((cell) => cell.classList.remove("now"));
        const sheet = sheets[Math.floor(step / 16)];
        if (sheet) sheet.querySelectorAll("tr").forEach((row) => row.cells[step % 16 + 1].classList.add("now"));
    };
    const stop = () => {
        if (source) { source.onended = null; source.stop(); }
        source = undefined;
        button.textContent = "Play";
        mark(-1);
    };
    const follow = () => {
        if (!source) return;
        const played = Math.max(0, context.currentTime - began), bar = 240 / SONG.tempo;
        mark(Math.floor((SONG.loop ? played % (sheets.length * bar) : played) / bar * 16));
        requestAnimationFrame(follow);
    };
    button.addEventListener("click", () => {
        if (source) return stop();
        // Without this, an iPhone or iPad in silent mode plays nothing.
        if (navigator.audioSession) navigator.audioSession.type = "playback";
        context = context || new AudioContext();
        // Safari can make it suspended, or suspend it later. Only a click can start it.
        if (context.state !== "running") context.resume();
        const song = render(), buffer = context.createBuffer(2, song.left.length, SONG.rate);
        buffer.copyToChannel(Float32Array.from(song.left), 0);
        buffer.copyToChannel(Float32Array.from(song.right), 1);
        source = context.createBufferSource();
        source.buffer = buffer;
        source.loop = SONG.loop;
        source.loopEnd = sheets.length * 240 / SONG.tempo;
        source.connect(context.destination);
        source.onended = stop;
        source.start();
        began = context.currentTime;
        button.textContent = "Stop";
        follow();
    });
} else {
    module.exports = { SONG, render };
}
