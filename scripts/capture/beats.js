// Loaded before rocco.js by scripts/capture_frames.shale. It presses keys
// only for a beat named "paused" (below). It watches the broadcast's own clock, the wall time the game logs
// with its graphics each step (game/web/index.html keeps the last line as
// window.roccoSoccerGraphics), and as the clock passes each of `beats`
// (BEATS_AT, "seconds:name" pairs) it saves the frame with the graphics
// laid over it, and notes the game's wall time at that frame, so a beat's
// time is checked by the game's clock, not the page's. Each frame's post
// carries that note, and last it posts beats.json with all of them.
//
// With FIXED_STEP (seconds; the capture's `step=`), every animation frame
// is handed a timestamp FIXED_STEP after the last one's, whatever the real
// time, so the engine's frame duration, and with it the broadcast's clock,
// moves the same way every run: each beat's frame is the same frame, and
// two builds can be compared frame for frame.
(function () {
	if (window.FIXED_STEP > 0) {
		var realFrame = window.requestAnimationFrame.bind(window);
		var lastReal = null;
		var fake = 0;
		window.requestAnimationFrame = function (callback) {
			return realFrame(function (stamp) {
				if (stamp !== lastReal) { lastReal = stamp; fake += window.FIXED_STEP * 1000; }
				callback(fake);
			});
		};
	}
	var t0 = performance.now();
	var lines = [];
	function now() { return Math.round(performance.now() - t0); }
	["warn", "log"].forEach(function (kind) {
		var original = console[kind];
		console[kind] = function () {
			lines.push(now() + " " + kind[0].toUpperCase() + " " + Array.from(arguments).map(String).join(" ").slice(0, 300));
			original.apply(console, arguments);
		};
	});
	window.addEventListener("error", function (e) { lines.push(now() + " X " + e.message); });
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }

	var beats = (window.BEATS_AT || "0.5:start").split(",").map(function (s) {
		var p = s.split(":");
		return { at: parseFloat(p[0]), name: p[1] };
	});
	var both = document.createElement("canvas");
	both.width = 960;
	both.height = 540;
	var bothContext = both.getContext("2d");

	function wallNow() {
		var g = window.roccoSoccerGraphics ? window.roccoSoccerGraphics() : null;
		return g ? parseFloat(g.wall) : -1;
	}

	// A beat named "paused" (put it last: the broadcast stays paused) is
	// taken after keys: Space to pause, shift and left to step back ten
	// frames, right to step on one; its note says the counter as it paused
	// and as it was saved, which should be nine frames apart.
	var KEYS = {
		Space: { key: " ", keyCode: 32 },
		ArrowLeft: { key: "ArrowLeft", keyCode: 37 },
		ArrowRight: { key: "ArrowRight", keyCode: 39 },
		ShiftLeft: { key: "Shift", keyCode: 16 }
	};
	function key(kind, code) {
		var k = KEYS[code];
		var e = new KeyboardEvent(kind, { key: k.key, code: code, keyCode: k.keyCode, which: k.keyCode, shiftKey: code === "ShiftLeft" ? kind === "keydown" : false, bubbles: true, cancelable: true });
		window.dispatchEvent(e);
	}
	var pausing = null;
	var script = [
		[0, function () { key("keydown", "Space"); }],
		[3, function () { key("keyup", "Space"); }],
		[6, function () { pausing.paused_counter = window.roccoSoccerGraphics().counter; key("keydown", "ShiftLeft"); key("keydown", "ArrowLeft"); }],
		[9, function () { key("keyup", "ArrowLeft"); key("keyup", "ShiftLeft"); }],
		[12, function () { key("keydown", "ArrowRight"); }],
		[15, function () { key("keyup", "ArrowRight"); }]
	];
	var SAVE_AFTER = 20;

	var shots = [];
	var next = 0;
	var frames = 0;
	function save(beat, wall, extra) {
		bothContext.drawImage(document.getElementById("canvas"), 0, 0, 960, 540);
		bothContext.drawImage(document.getElementById("graphics"), 0, 0, 960, 540);
		var graphics = window.roccoSoccerGraphics();
		var shot = { name: beat.name, beat_at: beat.at, wall: wall, at_ms: now(), frames: frames, graphics: graphics };
		for (var k in extra || {}) shot[k] = extra[k];
		shots.push(shot);
		post(beat.name, { png: both.toDataURL("image/png"), shot: shot });
	}
	function watch() {
		frames += 1;
		var wall = wallNow();
		if (pausing !== null) {
			var since = frames - pausing.from;
			script.forEach(function (s) { if (s[0] === since) s[1](); });
			if (since >= SAVE_AFTER) {
				save(pausing.beat, wall, { paused_counter: pausing.paused_counter });
				pausing = null;
				next += 1;
			}
		} else if (next < beats.length && wall >= beats[next].at) {
			var beat = beats[next];
			if (beat.name === "paused") {
				pausing = { beat: beat, from: frames, paused_counter: null };
				script[0][1]();
			} else {
				next += 1;
				save(beat, wall, null);
			}
		}
		if (next < beats.length) {
			requestAnimationFrame(watch);
		} else {
			post("beats", { shots: shots, lines: lines.slice(0, 60) }).then(function () { post("done", { lines: [] }); });
		}
	}
	window.addEventListener("rocco:ready", function () { requestAnimationFrame(watch); });
	["rocco:unsupported", "rocco:stopped"].forEach(function (name) {
		window.addEventListener(name, function (e) {
			lines.push(name + " " + JSON.stringify(e.detail || null));
			post("beats", { shots: shots, lines: lines }).then(function () { post("done", { lines: [] }); });
		});
	});
})();
