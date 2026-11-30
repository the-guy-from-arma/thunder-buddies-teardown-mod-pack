const fs = require('node:fs');
const path = require('node:path');

if (!process.argv[2]) throw new Error('Pass the path to a local copy of fengari-web.js.');
global.window = globalThis;
const lua = require(path.resolve(process.argv[2]));
const root = path.resolve(__dirname, '..');
const read = file => fs.readFileSync(file, 'utf8');

function script(file) {
    return read(file).replace(/^#version .*$/gm, '').replace(
        /^#include "([^"]+)"\s*$/gm,
        (_, include) => script(path.resolve(path.dirname(file), include)) + '\n'
    );
}

const mock = read(path.join(root, 'tests', 'multiplayer-engine.lua'));
for (const [source, checks] of [
    ['mods/oak_crew_online/crew.lua', 'crew-session.lua'],
    ['mods/oak_crew_online/crew.lua', 'crew-clock.lua'],
    ['mods/oak_crew_online/crew.lua', 'crew-comms.lua'],
    ['mods/oak_admin_tools/main.lua', 'admin-tool-policy.lua'],
]) {
    try {
        lua.load(
            mock + '\n' + script(path.join(root, source)) + '\n' + read(path.join(root, 'tests', checks)),
            '@' + source
        )();
    } catch (error) {
        console.error(error.message);
        process.exitCode = 1;
    }
}
