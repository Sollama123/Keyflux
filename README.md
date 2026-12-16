# Keyflux

**A minimalist, AI-coached typing trainer engineered to take intermediate typists (70+ WPM) past the 100 WPM barrier.**

Keyflux is a single, self-contained HTML file. No build step, no npm, no bundler, no server — open it and type. It pairs a fast, strict, real-world typing engine with deep telemetry (keystroke heatmap, bigram latency, finger-transition analysis), a ghost pacer you race in real time, a zero-dependency Web Audio key-sound synthesizer, a **Practice Lab** that generates drills from the exact keys you fumble, a data-driven **Improvement Roadmap**, and a live **AI coach** that reads your telemetry, writes a plan to fix it, **chats with you** about your typing — and **actually runs the plan**: it starts drills, sets your pacer, and executes multi-drill **workouts** on a timer. Use your own OpenRouter key, or point it at a **free local model** with no key at all.

> **Live:** [landing & features](https://sollama123.github.io/Keyflux/) · [launch the app](https://sollama123.github.io/Keyflux/app.html) · [source](https://github.com/Sollama123/Keyflux)

![Keyflux — mid-test](docs/hero.png)

![Single file](https://img.shields.io/badge/single--file-app.html-7c9cff?style=flat-square)
![Dependencies](https://img.shields.io/badge/dependencies-0-brightgreen?style=flat-square)
![No build step](https://img.shields.io/badge/build%20step-none-a37bff?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-blue?style=flat-square)
![PRs Welcome](https://img.shields.io/badge/PRs-welcome-success?style=flat-square)
![AI](https://img.shields.io/badge/AI-BYOK%20or%20local-ff8a5c?style=flat-square)
![Works offline](https://img.shields.io/badge/offline-yes-3ddc97?style=flat-square)

---

## Why

Most typing sites are built for beginners — they get you to 60 WPM and stop being useful. Once you're fast, the bottleneck isn't your top speed, it's **consistency and a handful of slow bigrams**. Keyflux is built around that idea:

- It measures *where* you lose milliseconds (per-key latency, slowest bigrams, worst finger transitions).
- It races you against a configurable ghost so you learn to hold a pace, not spike and crash.
- It turns those measurements into **targeted drills** (Practice Lab) and a **prioritised plan** (Improvement Roadmap).
- It can hand your weakest patterns to an LLM that generates prose designed to hammer exactly those keys.

---

## Features

### ⌨️ Pro typing engine
- **Strict Real-World Mode (default)** — you must fix a typo with `Backspace` before you can advance past the word, just like real editing. `Option+Delete` / `Ctrl+Backspace` deletes a whole word.
- **Flow Mode** — typos never block progress; good for building raw rhythm.
- **Fluid sliding caret** with smooth line-scrolling for long passages and code.
- Live **WPM / raw WPM / accuracy / consistency / timer / word counter**.

### ✦ AI Coach — bring a key, or run a free local model
Two providers, one coach. Pick a side in the **AI** modal:

| Provider | What you need | Good for |
| --- | --- | --- |
| **OpenRouter** (BYOK) | An [OpenRouter key](https://openrouter.ai/keys); key stays in `localStorage` and goes straight to OpenRouter | The strongest models, no local setup |
| **Local gateway** | Any OpenAI-compatible server at `http://127.0.0.1:8787/v1` — e.g. [free-model-provider](https://github.com/OLLAMA123/free-model-provider) — **no key** | Free, private, offline-friendly; works out of the box in the native app |

- Paste a key or a gateway URL in the **AI** modal — stored **only in `localStorage`**, never sent to any Keyflux server (there isn't one).
- Pick a model — default `deepseek/deepseek-chat` on OpenRouter, `kilo/nvidia/nemotron-3.5-super-vl:free` on a local gateway. Both fields are fully editable, and **Fetch models** lists what your gateway actually serves.
- **AI Adaptive Drill**: Keyflux sends your *Top 5 slowest bigrams, missed characters, weak keys, current WPM, accuracy and target WPM* to the model and asks for a strict JSON object:

  ```json
  {
    "text": "A realistic 40–50 word paragraph packed with your exact weak bigrams…",
    "coachFeedback": "Two sentences naming what caused the slowdown and how to lock in.",
    "focusDrillLabel": "Targeting: br / th / shift-keys"
  }
  ```

  The generated paragraph becomes your next test; the feedback and label appear in the coach panel.
- **Analyse my typing**: a second, deeper action sends your *full* telemetry (WPM, accuracy, consistency, slowest bigrams, missed characters, worst transitions, weak keys, recent trend) and returns a structured plan — a blunt summary, **strengths**, **weaknesses**, a 3–5 step **roadmap**, and a **weekly plan**. It renders right inside the Improvement Roadmap modal.
- **Chat coach** — a full conversational panel (`✦ Ask the coach`, the palette, or the sidebar). Ask *"why am I stuck at 80 WPM?"*, *"what should I drill today?"*, *"how do I fix my accuracy?"* or *"plan my week"*. The coach is fed a live snapshot of your telemetry as its system context, so it answers with **your** keys, bigrams and numbers — and it keeps the conversation thread. **Without a key it still works**: a data-driven offline coach answers the same questions heuristically from your sessions.
- **Coach actions** — the coach doesn't just talk. Say *"give me today's drills"* and a **timed workout** starts; *"set today's practice"* and it writes your **Daily Practice**; *"drill my weak keys j e i"* and a passage built from those letters loads; *"set my target to 95"* and the ghost pacer moves. See below.
- **Works fully offline.** A rich built-in bank of **30+ realistic quotes and programming snippets** (JavaScript, Python, SQL, Rust) plus the offline roadmap and offline chat coach mean anyone cloning this repo can train immediately — no key required.

### ⚡ Coach Actions — the AI can actually drive the app
Ask for something and it happens. The model replies in normal prose and ends with a hidden `actions` block that Keyflux strips, validates and executes — then shows a receipt chip under the message (`✓ Started drill · Home-row fundamentals`).

| Say this | What runs |
| --- | --- |
| *"give me today's drills"* / *"plan my next 10 minutes"* | Starts a **workout**: 1–6 drills back-to-back with a timer per block |
| *"what's my daily?"* / *"set today's practice"* | Writes and starts **today's Daily Practice**, and moves your streak |
| *"drill my weak keys (j e i)"* | Builds a passage from those exact letters and starts it |
| *"start the bigram drill"* | Starts the matching Practice Lab drill (weak keys, bigrams, finger, home row, numbers, capitals, punctuation) |
| *"build my roadmap"* | Opens the data-driven Improvement Roadmap |
| *"analyse my typing"* | Runs the deep AI analysis and renders the plan |
| *"start a quotes test"* / *"code test"* | Switches mode and starts the test |
| *"set my target to 95"* | Moves the ghost pacer (40–220 WPM) |
| *"turn on strict mode"* / *"sound off"* | Changes a training preference |
| *"open the lab"* / *"open settings"* / *"dashboard"* | Opens that view |
| *"restart"* / *"zen on"* | Restarts the test / toggles Zen Focus |

Guardrails: every action is checked against a whitelist with typed values, capped at three per reply, and the coach **cannot** clear your data, export files, spend money or touch your API key. Workout and daily steps are validated (real drill IDs, 30–600 s each, max 6) and drills that need telemetry you don't have yet are swapped for the closest always-available drill instead of silently skipped. Turn the whole capability off with **Settings → Tracking → Let the coach control the app**, or the `⚡ Actions` pill in the chat footer. Offline, the same imperatives are parsed locally so the buttons still work without a key.

| AI modal (key or gateway) | Chat coach | Workout running |
| --- | --- | --- |
| ![AI settings](docs/ai.png) | ![Chat coach](docs/chat.png) | ![Coach workout](docs/workout.png) |

### 🏋️ Coach Workouts — plans that actually run
Most "AI training plan" features stop at a list. Keyflux executes it. When the coach proposes a multi-step session it emits a `workout` action, and the app runs the blocks in order:

- A slim **workout HUD** sits above the typing area: current drill, `step 2 / 4`, a progress bar and a countdown.
- Each block ends on its own: finish the passage, or let the timer expire — the next drill loads automatically.
- **Skip** jumps ahead, **End** stops the workout without losing the sessions you already logged.
- Results are shown once, at the end, so the whole workout reads as one training session.
- Steps are validated before anything starts: real drill IDs, 30–600 seconds each, at most 6 blocks, and a fallback drill when a telemetry-hungry block (bigrams, weak keys) has no data yet.

The model is instructed to prefer one `workout` action over a scatter of single drills, so "give me today's drills", "plan my next 10 minutes" and "build me a 5-minute warm-up" all produce something you can start typing immediately — including with the offline coach, no key required.

![Keyflux — asking the coach for a 10-minute plan, and the workout starting](docs/demo.gif)

### 🗓️ Daily Practice — a trainer that shows up every day
Most typing apps hand you a random passage. Keyflux's coach acts like a trainer with a plan: it prescribes a **session for today**, runs it, and keeps a **streak**.

- The **Daily Practice** card lives in the coach sidebar: today's blocks, their times and a **🔥 day streak**.
- **One click to start.** The plan runs like a workout — warm-up → weak-key focus → finisher — auto-advancing through the blocks so it's a single continuous session (~7 minutes by default).
- **Built offline from your telemetry.** No key needed: it targets the exact keys you miss and the bigrams that cost you the most milliseconds, then rotates the finisher day to day. With no data yet it falls back to a fundamentals set so you can still build the habit.
- **The AI coach can write it.** Ask in chat (*"set today's daily practice"*, or hit **✦ Ask** on the card) and the coach emits a `daily` action with a real plan; with an API key or a local gateway that plan is tailored to your numbers and can carry a one-line note.
- **Streaks that mean something.** Finish the session and the streak increments — consecutive days stack, a missed day resets it, and your best-ever streak is kept. Local-only, like everything else.

![Daily Practice](docs/daily.png)

### ▲ Practice Lab — drills built from *your* weak spots
Every drill is generated on the fly from your own keystroke telemetry. Finish a few tests and the data-driven drills **unlock automatically**; the ones that matter most to you are tagged **recommended**.

![Practice Lab](docs/lab.png)

| Drill | What it targets | Powered by |
| --- | --- | --- |
| **Weak-key words** | Words built from the individual keys you miss and type slowest | `telemetry.keys` + `telemetry.miss` |
| **Slow-bigram hammer** | Reps packed with the two-letter transitions that cost you the most ms | `telemetry.bigrams` |
| **Weak-finger drill** | The finger with the worst accuracy and latency across every key it owns | `telemetry.keys` × finger map |
| **Home-row fundamentals** | Clean, automatic motion anchored on `a s d f` / `j k l ;` | built-in |
| **Numbers & symbols** | Digits, operators and shift-symbols — the usual weak spot for fast typists | built-in |
| **Common-word sprint** | The most frequent English words, back to back, for raw speed | built-in word bank |
| **Capitals & shift** | Proper nouns and sentence starts — shift-key timing and pinky reach | built-in |
| **Punctuation & rhythm** | Commas, semicolons and steady pacing without breaking stride | built-in |

Pick a drill from the sidebar, the **Practice Lab** modal, or the `Cmd/Ctrl + K` palette (all eight drills are palette commands). The drill loads into the typing area with its focus label and starts immediately.

### ⤴ Improvement Roadmap
A prioritised, data-driven plan that re-writes itself after every session. It reads your **last 5 sessions** plus your cumulative telemetry and emits an ordered timeline of steps — each with a phase, a focus, a concrete target and a one-sentence *why* that cites your actual numbers — and each wired to the drill that fixes it.

![Improvement Roadmap](docs/roadmap.png)

- Seals accuracy leaks first (naming the exact keys driving your errors).
- Re-trains your slowest keys and hammers your slow bigrams.
- Fixes the finger that's dragging and smooths out uneven rhythm.
- Closes the gap to your ghost-pacer target, then raises the ceiling.
- **No sessions yet?** It falls back to a universal 4-week starter path so day one is still useful.
- Want it deeper? Hit **✦ Deep AI analysis** to layer an LLM-written plan on top.

### 🎯 Adjustable Ghost Pacer
- A pace car races across the progress bar at a configurable target speed (**80 → 140 WPM**, default **100**).
- Live **ahead / behind delta** in milliseconds, with optional pace chime.

### 📊 Deep telemetry & analytics
- **Interactive QWERTY heatmap** on the results screen — every key is colour-coded by your average latency and error rate. Hover any key for exact `ms` and `%` accuracy.
- **Slowest bigrams** and **worst finger transitions** breakdowns.
- **Canvas multi-line chart** plotting raw WPM, net WPM and consistency across sessions.
- **Live keystroke tracking** — your heatmap, bigrams and weak-key stats update in real time, and each keystroke is written to the stats database *as you type*, so an abandoned or interrupted test never loses data.
- Everything is saved to `localStorage`, with **Export JSON** and per-dataset clearing.

![Session report](docs/results.png)

### ⚙️ Settings, data control & updates
- **Tracking** — toggle **live keystroke tracking**, **log unfinished sessions** (count a test in your history even if you never finish it), and **let the coach control the app** (allow chat actions like starting drills or changing the pacer).
- **Data & storage** — choose an **auto-clear policy** (`Never`, `On every launch`, prune history older than `7 days` / `30 days`), toggle the **confirm-before-clearing** guard, watch live counters (sessions, keys, chars, chat), and clear any slice individually: **history**, **telemetry**, **chat**, or **everything**.
- **Updates** — an **auto update check** on launch (or a manual **Check for updates**) compares your build against the repo's [`version.json`](version.json) and reports `up to date` / `update available`. No store, no auto-installer, no server.

Reachable from the topbar **⚙ Settings** button, the sidebar, or `⌘K → Settings…`.

![Settings, data & updates](docs/settings.png)

### 🔊 Synthesized sound engine
- Zero-dependency **Web Audio API** synthesizer. Profiles: `Off`, `Thocky Mechanical`, `Crisp Tactile`, `Soft Bubble`, plus a subtle **error chime** and **pace chime** toggle. No audio files, nothing to download.

### 🎨 Design
- Ultra-clean minimalist dark mode inspired by **Monkeytype**, **Linear** and **Raycast**.
- `#0d0f12` canvas, `#161920` elevated cards, hairline `#262b36` borders, **JetBrains Mono / Fira Code** for typing and **Inter** for UI.
- Glassmorphic modals, micro-interactions everywhere, a `Cmd/Ctrl + K` command palette, and a distraction-free **Zen Focus** mode that fades the sidebars away the moment you start typing.

![Command palette](docs/palette.png)

---

## Quick start

There is nothing to install. The web app is `app.html`; `index.html` is the marketing/landing page that links to it.

```bash
git clone https://github.com/Sollama123/Keyflux.git
cd Keyflux
open app.html             # macOS — the actual app
xdg-open app.html         # Linux
start app.html            # Windows
open index.html           # the landing page instead
```

Or just double-click `app.html`. For the AI coach, serve it over `http://` (any static server works) so the browser treats it as a first-class origin:

```bash
python3 -m http.server 8000
# then open http://localhost:8000/app.html
```

The typing engine, quotes, code snippets, telemetry, heatmap and sounds all work with **zero configuration**. The AI coach needs either an OpenRouter key or a [free local gateway](#free-local-models-no-api-key) — and the offline coach covers you until then.

### Run it as a native macOS app

Prefer a real app window with its own Dock icon and menu bar? The `app/` folder contains a tiny Swift/WebKit wrapper — no Electron, no runtime to install, just the Xcode Command Line Tools.

```bash
./app/build.sh          # compiles and assembles dist/Keyflux.app
open dist/Keyflux.app
```

The wrapper hosts `app.html` in a `WKWebView` and serves the assets from an in-process HTTP server bound to `127.0.0.1`, so the page gets a normal origin and `localStorage`, `fetch` and web fonts behave exactly as they do in a browser. It ships with a hidden title bar, custom **Edit / View / Window** menus (with working Undo, Copy, Paste, Find and reload), a dedicated drag strip, and an ad-hoc code signature. Drag it to `/Applications` if you want it permanently installed.

---

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| `Tab` then `Enter` | Restart the current test |
| `Esc` | Restart the test (closes a modal if one is open) |
| `Cmd/Ctrl + K` | Open the command palette (modes, sounds, pacer speed, drills, roadmap…) |
| `Alt + Z` | Toggle Zen Focus |
| `Option + Delete` / `Ctrl + Backspace` | Delete the whole word |
| `Enter` / `Shift + Enter` | In the chat coach: send / new line |
| `↑` `↓` `↵` `Esc` | Navigate / run / close the command palette |

---

## Modes

| Mode | What it is |
| --- | --- |
| **AI Drill** | A live paragraph generated by your AI provider (OpenRouter or a local gateway) from your own weak spots. |
| **Quotes** | Curated, realistic sentences with natural punctuation and capitalisation. |
| **Code** | Programming snippets (JavaScript, Python, SQL, Rust) across multiple lines. |
| **Custom** | Paste any text you like — a book passage, docs, a tricky code file. |
| **Practice Drill** | A targeted drill from the Practice Lab, generated from your telemetry. |

Pick a mode from the top bar, the left panel, the Practice Lab, or the `Cmd/Ctrl + K` palette.

---

## How the analytics drive the recommendations

Keyflux records a rolling statistical model of your typing in `localStorage`:

- per-key `{ n, sum, err }` — sample count, summed inter-key time, error count → **average latency & error rate per key**;
- per-bigram `{ n, sum, err }` — the same for consecutive character pairs;
- per finger-transition `{ n, sum, err }` — derived from a QWERTY finger map;
- `miss` — how often each expected character was typed wrong.

Those four tables are queried by the Practice Lab, the roadmap, and the AI payload, so every suggestion traces back to numbers you actually produced.

---

## Free local models (no API key)

Keyflux speaks the OpenAI chat-completions protocol, so any local server that does the same can be its brain. The zero-setup option is [free-model-provider](https://github.com/OLLAMA123/free-model-provider) — a small Python gateway that exposes ~23 free models behind `http://127.0.0.1:8787/v1` and needs no key:

```bash
git clone https://github.com/OLLAMA123/free-model-provider.git
cd free-model-provider
python3 gateway.py --port 8787       # keep this window open
```

Then in Keyflux: **✦ AI → Local gateway**, URL `http://127.0.0.1:8787/v1`, leave the key empty, hit **Fetch models**, and pick one. Default: `kilo/nvidia/nemotron-3.5-super-vl:free` — it holds a conversation, emits valid action JSON, and will run a full workout from a sentence like *"give me a 5 minute plan"*.

**The macOS app proxies the gateway for you.** Browsers block cross-origin requests to a server that sends no CORS headers (this one doesn't), so a plain `app.html` tab may refuse the call. The native wrapper serves `/local-ai/*` from its own `127.0.0.1` origin and forwards it to `127.0.0.1:8787`, so the page only ever talks same-origin:

```
page → http://127.0.0.1:<app-port>/local-ai/v1/chat/completions → http://127.0.0.1:8787/v1/chat/completions
```

That proxy is deliberately narrow: it only forwards `/local-ai/*`, only to loopback, and only for the local gateway. In a browser tab you can instead run a gateway that answers `OPTIONS` and sends `Access-Control-Allow-Origin` — any OpenAI-compatible one will do (Ollama, LM Studio, llama.cpp, LiteLLM…).

Free tiers move fast: if a model starts returning `permission.rejected` or `429`, hit **Fetch models** and pick another. Nothing else in the app changes — drills, roadmap, chat, workouts and the offline coach all work with zero AI configured.

---

## Bring Your Own Key (BYOK) — OpenRouter

Keyflux does **not** ship with, proxy, or pay for any API access. You bring your own [OpenRouter](https://openrouter.ai) key.

1. Create a key at **<https://openrouter.ai/keys>**.
2. In Keyflux, click **✦ AI** (top bar) or **Manage API key** (left panel).
3. Paste your key, pick a model (default `deepseek/deepseek-chat`), and hit **Save**. Use **Test connection** to verify.
4. Hit **✦ Generate Adaptive Drill** for a personalised passage, **✦ Analyse my typing** for a full improvement plan, or **✦ Ask the coach** to chat about your typing.

**Privacy & security**

- Your key lives in `localStorage` under `keyflux.settings.v1` and is sent **only** to `https://openrouter.ai/api/v1/chat/completions`.
- There is no backend. Nothing is logged, collected or transmitted anywhere else.
- The export feature deliberately **omits your API key**.
- No key? Everything still works — the AI coach falls back to a local, data-driven insight, the roadmap is fully offline, and the built-in content bank covers your typing.

---

## Local data

Keyflux keeps everything on your machine:

| `localStorage` key | Contents |
| --- | --- |
| `keyflux.settings.v1` | Preferences, model, API key, custom text, tracking & data policy |
| `keyflux.history.v1` | Per-session results (last 200) |
| `keyflux.telemetry.v1` | Cumulative per-key, bigram, transition and miss statistics |
| `keyflux.chat.v1` | Your chat-coach conversation (last 80 messages) |
| `keyflux.daily.v1` | Daily Practice: today's plan, streak, best and per-day log |
| `keyflux.meta.v1` | Update-check bookkeeping (last check, latest seen version) |

Use **Export JSON** (results screen or Settings) to download a snapshot (API key excluded), and the **Settings → Data & storage** panel to clear history, telemetry, chat or everything.

---

## Tech notes

- **One file, ~0 dependencies.** All the app's CSS and JS are inlined in `app.html`.
- Fonts load from Google Fonts; the app degrades gracefully to system monospace/UI fonts offline.
- Rendering is plain DOM with a `requestAnimationFrame` loop for stats, pacer and caret.
- Charts are drawn by hand on `<canvas>` — no charting library.
- Sound is generated with oscillators and filtered noise buffers via the Web Audio API.
- Telemetry is computed live; with **live tracking** on it is written to `localStorage` in coalesced bursts (≈1.2s) and flushed on `pagehide`, so long or interrupted sessions are never lost.
- The **update checker** fetches `version.json` from GitHub Pages (falling back to `raw.githubusercontent.com`) — both send `Access-Control-Allow-Origin: *`, so it works from `file://`, the native app and the web.
- **Incoming text is normalised before it enters the engine.** Curly quotes, em/en dashes, ellipses, non-breaking spaces and accented Latin letters (the things AI models and pasted prose love) are folded to their keyboard-typeable ASCII equivalents, so a character you can't physically press can never lock a word. (This fixed a real Strict-Mode bug where a single `’` or `—` made a word impossible to complete.)

```
Keyflux/
├── index.html        # landing / features page (GitHub Pages root)
├── app.html          # the entire application (web)
├── version.json      # current version, read by the in-app update checker
├── README.md
├── LICENSE
├── docs/             # README screenshots
└── app/              # optional native macOS wrapper
    ├── main.swift    #   WKWebView shell + loopback asset server
    ├── Info.plist    #   bundle metadata
    ├── AppIcon.png   #   icon source
    └── build.sh      #   compiles dist/Keyflux.app
```

The web app is still one self-contained file (`app.html`) — the `app/` folder is a thin, optional shell around it, and `index.html` is just the landing page.

---

## Browser support

Modern Chromium, Firefox and Safari (desktop). Audio requires a user gesture to unlock, which happens on your first click. The app is designed for desktop monitors and laptops; small screens collapse the sidebars.

---

## Roadmap

- [ ] Timed modes (15 / 30 / 60s) and word-count presets
- [ ] Custom word lists and language packs
- [ ] Shareable result cards (image export)
- [ ] Per-language heatmaps
- [ ] Drill history & spaced repetition for weak patterns

Contributions and forks are welcome — open an issue or a PR.

---

## Acknowledgements

Design and interaction inspiration: **Monkeytype**, **Linear**, **Raycast**. Typing-test conventions (strict word locking, raw vs. net WPM, consistency) follow the Monkeytype school of thought.

## License

MIT — see [LICENSE](LICENSE).
