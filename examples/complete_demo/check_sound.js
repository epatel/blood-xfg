// Is what the page plays the same sound as in a file? node check_sound.js web/machine.js FILE.wav...
const { SONG, render } = require(require("path").resolve(process.argv[2]));
const fs = require("fs");
const song = render();
for (const name of process.argv.slice(3)) {
    const file = fs.readFileSync(name), length = (file.length - 44) / 4;
    if (length !== song.left.length) throw new Error(`${name} has ${length} samples, and the page ${song.left.length}`);
    let loud = 0, off = 0;
    for (let i = 0; i < length; i++)
        [song.left, song.right].forEach((side, k) => {
            const v = file.readInt16LE(44 + i * 4 + k * 2);
            loud = Math.max(loud, Math.abs(v));
            // The last bit can be rounded another way.
            off = Math.max(off, Math.abs(v - Math.floor(side[i] * 32767 + 0.5)));
        });
    if (off > 1) throw new Error(`${name} differs by ${off} from what the page plays`);
    if (loud < 3000) throw new Error(`${name} is nearly silent`);
}
console.log(`${SONG.name}: ${song.bars} bars`);
