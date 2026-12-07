// Observe the game's final WebGL backbuffer. Browser animation callbacks alone also
// fire between capped game frames, and the 3D scene draws into its own framebuffer.
async function observe(page) {
    await page.addInitScript(() => {
        const gl = WebGL2RenderingContext.prototype;
        const surfaces = new WeakMap();
        const bind = gl.bindFramebuffer;
        gl.bindFramebuffer = function (target, buffer) {
            if (target === this.FRAMEBUFFER || target === this.DRAW_FRAMEBUFFER) {
                surfaces.set(this, buffer === null);
            }
            return bind.apply(this, arguments);
        };
        let timestamp = 0;
        function clock(time) {
            timestamp = time;
            requestAnimationFrame(clock);
        }
        requestAnimationFrame(clock);
        let collecting = false;
        let first = null;
        let previous = null;
        let count = 0;
        let stalls = 0;
        const intervals = new Map();
        for (const key of ['drawElements', 'drawArrays', 'blitFramebuffer', 'drawElementsInstanced', 'drawArraysInstanced']) {
            const draw = gl[key];
            gl[key] = function () {
                if (collecting && this.canvas.id === 'canvas' && surfaces.get(this) !== false && timestamp !== previous) {
                    if (previous === null) {
                        first = timestamp;
                    } else {
                        const delta = timestamp - previous;
                        const us = Math.round(delta * 1000);
                        intervals.set(us, (intervals.get(us) || 0) + 1);
                        if (delta > 50.5) stalls++;
                        count++;
                    }
                    previous = timestamp;
                }
                return draw.apply(this, arguments);
            };
        }
        window.mithilaRoadFrames = {
            start() { collecting = true; },
            finish() {
                collecting = false;
                if (!count || previous <= first) throw new Error('No game frame presentations were observed');
                const bins = [...intervals].sort(([a], [b]) => a - b);
                function percentile(p) {
                    let remaining = Math.ceil(count * p);
                    for (const [us, n] of bins) {
                        remaining -= n;
                        if (remaining <= 0) return us / 1000;
                    }
                }
                const seconds = (previous - first) / 1000;
                return {seconds, frames: count, mean_fps: count / seconds,
                    p50_ms: percentile(.5), p95_ms: percentile(.95), p99_ms: percentile(.99),
                    max_ms: bins[bins.length - 1][0] / 1000, intervals_above_50_5_ms: stalls};
            }
        };
    });
}

function options(args, seconds) {
    const read = (prefix, fallback) => Number(args.find(arg => arg.startsWith(prefix))?.slice(prefix.length) ?? fallback);
    const quality = read('--quality=', 0);
    const cap = read('--cap=', 30);
    if (![0, 1, 2].includes(quality) || ![30, 60].includes(cap) || !Number.isFinite(seconds) || seconds < 15) {
        throw new Error('The Rama road test requires a graphics level from 0 to 2, a 30 or 60 FPS cap and at least 15 seconds');
    }
    return {quality, cap, seconds};
}

async function play({page, click, wait, state, output}, config) {
    const fs = require('node:fs');
    const path = require('node:path');
    const preset = ['Smooth', 'HD', 'Ultra HD'][config.quality];
    await click('Display and sound');
    await click(preset);
    await click(config.cap + ' FPS');
    await wait(s => s.quality === config.quality && s.cap === config.cap, 'Confirm road settings');
    await click('Back');
    await click('Begin in Mithila');
    const opening = await wait(s => s.scene === 'road' && s.film_ready, 'Playable road', 100000);
    const origin = opening.hero[2];
    await page.keyboard.down('KeyW');
    await wait(s => s.hero[2] < origin - .95, 'Rama walks from his starting mark');
    await page.keyboard.up('KeyW');
    await page.keyboard.press('KeyV');
    await page.waitForTimeout(1300);
    const takes = new Set();
    let holding = '';
    let sprint = false;
    let legs = 0;
    const started = performance.now();
    await page.evaluate(() => window.mithilaRoadFrames.start());
    while (performance.now() - started < config.seconds * 1000) {
        const s = await state();
        if (s.mode !== 'story' || s.scene !== 'road' || !s.film_ready || s.gate) {
            throw new Error('Rama left the opening road during the measurement');
        }
        takes.add(s.rig.clip);
        let direction = holding || 'KeyW';
        if (s.hero[2] < origin - 5.15) direction = 'KeyS';
        if (s.hero[2] > origin - .42) direction = 'KeyW';
        if (direction !== holding) {
            if (holding) await page.keyboard.up(holding);
            await page.keyboard.down(direction);
            holding = direction;
            legs++;
            const run = legs % 4 === 2 || legs % 4 === 3;
            if (run !== sprint) {
                if (run) await page.keyboard.down('ShiftLeft');
                else await page.keyboard.up('ShiftLeft');
                sprint = run;
            }
        }
        await page.waitForTimeout(160);
    }
    const frames = await page.evaluate(() => window.mithilaRoadFrames.finish());
    const ended = performance.now();
    await page.keyboard.up(holding);
    if (sprint) await page.keyboard.up('ShiftLeft');
    if (!takes.has('road/Jog') || !takes.has('chapter/PaceRama') || legs < 2) {
        throw new Error('The movement sample did not include walking, running and turning');
    }
    const seen = await state();
    const readings = config.platform.filter(row => row.seconds * 1000 + config.launch >= started &&
        row.seconds * 1000 + config.launch <= ended);
    function sensor(key) {
        const values = readings.map(row => row.platform?.[key]).filter(Number.isFinite).sort((a, b) => a - b);
        if (!values.length) return null;
        const mid = Math.floor(values.length / 2);
        const median = values.length % 2 ? values[mid] : (values[mid - 1] + values[mid]) / 2;
        return {samples: values.length, median, max: values[values.length - 1]};
    }
    const result = {graphics: preset, target_fps: config.cap, ...frames, turns: legs - 1,
        takes: [...takes], final_3d_pixels: seen.surface.pixels, measurement_start_s: (started - config.launch) / 1000, measurement_end_s: (ended - config.launch) / 1000,
        acpi_zone_c: sensor('zone_celsius'), whole_package_watts: sensor('package_watts')};
    fs.writeFileSync(path.join(output, 'road.json'), JSON.stringify(result, null, 2) + '\n');
    return 'RAMAYANA_RESULT ' + JSON.stringify({ok: true, road: result});
}

module.exports = {observe, options, play};
