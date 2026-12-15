# LockIn100

**A minimalist, AI-powered typing trainer engineered to take intermediate typists (70+ WPM) past the 100 WPM barrier.**

LockIn100 is a single, self-contained HTML file. No build step, no npm, no bundler, no server — open it and type. It pairs a fast, strict, real-world typing engine with deep telemetry (keystroke heatmap, bigram latency, finger-transition analysis), a ghost pacer you race in real time, a zero-dependency Web Audio key-sound synthesizer, and a live **OpenRouter AI coach** that writes adaptive drills packed with *your* exact weak bigrams.

![Single file](https://img.shields.io/badge/single--file-index.html-7c9cff?style=flat-square)
![Dependencies](https://img.shields.io/badge/dependencies-0-brightgreen?style=flat-square)
![No build step](https://img.shields.io/badge/build%20step-none-a37bff?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-blue?style=flat-square)
![PRs Welcome](https://img.shields.io/badge/PRs-welcome-success?style=flat-square)

---

## Why

Most typing sites are built for beginners — they get you to 60 WPM and stop being useful. Once you're fast, the bottleneck isn't your top speed, it's **consistency and a handful of slow bigrams**. LockIn100 is built around that idea:

- It measures *where* you lose milliseconds (per-key latency, slowest bigrams, worst finger transitions).
- It races you against a configurable ghost so you learn to hold a pace, not spike and crash.
- It can hand your weakest patterns to an LLM that generates prose designed to hammer exactly those keys.

---

## Features

### ⌨️ Pro typing engine
- **Strict Real-World Mode (default)** — you must fix a typo with `Backspace` before you can advance past the word, just like real editing. `Option+Delete` / `Ctrl+Backspace` deletes a whole word.
- **Flow Mode** — typos never block progress; good for building raw rhythm.
- **Fluid sliding caret** with smooth line-scrolling for long passages and code.
- Live **WPM / raw WPM / accuracy / consistency / timer / word counter**.

### ✦ OpenRouter Live AI Coach (BYOK)
- Paste your own OpenRouter key in the **AI Settings** modal — stored **only in `localStorage`**, sent straight to OpenRouter, never to any LockIn100 server (there isn't one).
- Pick a model — default `deepseek/deepseek-chat`, and the field is fully editable (plus quick presets).
- **AI Adaptive Drill**: LockIn100 sends your *Top 5 slowest bigrams, missed characters, weak keys, current WPM, accuracy and target WPM* to OpenRouter and asks for a strict JSON object:

  ```json
  {
    "text": "A realistic 40–50 word paragraph packed with your exact weak bigrams…",
    "coachFeedback": "Two sentences naming what caused the slowdown and how to lock in.",
    "focusDrillLabel": "Targeting: br / th / shift-keys"
  }
  ```

  The generated paragraph becomes your next test; the feedback and label appear in the coach panel.
- **Works fully offline.** A rich built-in bank of **30+ realistic quotes and programming snippets** (JavaScript, Python, SQL, Rust) means anyone cloning this repo can train immediately — no key required.

### 🎯 Adjustable Ghost Pacer
- A pace car races across the progress bar at a configurable target speed (**80 → 140 WPM**, default **100**).
- Live **ahead / behind delta** in milliseconds, with optional pace chime.

### 📊 Deep telemetry & analytics
- **Interactive QWERTY heatmap** on the results screen — every key is colour-coded by your average latency and error rate. Hover any key for exact `ms` and `%` accuracy.
- **Slowest bigrams** and **worst finger transitions** breakdowns.
- **Canvas multi-line chart** plotting raw WPM, net WPM and consistency across sessions.
- Everything is saved to `localStorage`, with **Export JSON** and **Reset stats**.

### 🔊 Synthesized sound engine
- Zero-dependency **Web Audio API** synthesizer. Profiles: `Off`, `Thocky Mechanical`, `Crisp Tactile`, `Soft Bubble`, plus a subtle **error chime** and **pace chime** toggle. No audio files, nothing to download.

### 🎨 Design
- Ultra-clean minimalist dark mode inspired by **Monkeytype**, **Linear** and **Raycast**.
- `#0d0f12` canvas, `#161920` elevated cards, hairline `#262b36` borders, **JetBrains Mono / Fira Code** for typing and **Inter** for UI.
- Glassmorphic modals, micro-interactions everywhere, and a distraction-free **Zen Focus** mode that fades the sidebars away the moment you start typing.

---

## Quick start

There is nothing to install.

```bash
git clone https://github.com/<your-username>/LockIn100.git
cd LockIn100
open index.html          # macOS
# xdg-open index.html    # Linux
# start index.html       # Windows
```

Or just double-click `index.html`. For the AI coach, serve it over `http://` (any static server works) so the browser treats it as a first-class origin:

```bash
python3 -m http.server 8000
# then open http://localhost:8000
```

The typing engine, quotes, code snippets, telemetry, heatmap and sounds all work with **zero configuration**.

### Run it as a native macOS app

Prefer a real app window with its own Dock icon and menu bar? The `app/` folder contains a tiny Swift/WebKit wrapper — no Electron, no runtime to install, just the Xcode Command Line Tools.

```bash
./app/build.sh          # compiles and assembles dist/LockIn100.app
open dist/LockIn100.app
```

The wrapper hosts `index.html` in a `WKWebView` and serves the assets from an in-process HTTP server bound to `127.0.0.1`, so the page gets a normal origin and `localStorage`, `fetch` and web fonts behave exactly as they do in a browser. Drag it to `/Applications` if you want it permanently installed.

---

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| `Tab` then `Enter` | Restart the current test |
| `Esc` | Restart the test (closes a modal if one is open) |
| `Cmd/Ctrl + K` | Open the command palette (switch modes, sounds, pacer speed, reset…) |
| `Alt + Z` | Toggle Zen Focus |
| `Option + Delete` / `Ctrl + Backspace` | Delete the whole word |
| `↑` `↓` `↵` `Esc` | Navigate / run / close the command palette |

---

## Modes

| Mode | What it is |
| --- | --- |
| **AI Drill** | A live paragraph generated by your OpenRouter model from your own weak spots. |
| **Real Quotes** | Curated, realistic sentences with natural punctuation and capitalisation. |
| **Code** | Programming snippets (JavaScript, Python, SQL, Rust) across multiple lines. |
| **Custom** | Paste any text you like — a book passage, docs, a tricky code file. |

Pick a mode from the top bar, the left panel, or the `Cmd/Ctrl + K` palette.

---

## Bring Your Own Key (BYOK) — OpenRouter

LockIn100 does **not** ship with, proxy, or pay for any API access. You bring your own [OpenRouter](https://openrouter.ai) key.

1. Create a key at **<https://openrouter.ai/keys>**.
2. In LockIn100, click **✦ AI** (top bar) or **OpenRouter Settings** (left panel).
3. Paste your key, pick a model (default `deepseek/deepseek-chat`), and hit **Save**. Use **Test connection** to verify.
4. Hit **✦ Generate Adaptive Drill** to get a personalised passage and coaching insight.

**Privacy & security**

- Your key lives in `localStorage` under `lockin100.settings.v1` and is sent **only** to `https://openrouter.ai/api/v1/chat/completions`.
- There is no backend. Nothing is logged, collected or transmitted anywhere else.
- The export feature deliberately **omits your API key**.
- No key? Everything still works — the AI coach falls back to a local, data-driven insight and the built-in content bank.

---

## Local data

LockIn100 keeps everything on your machine:

| `localStorage` key | Contents |
| --- | --- |
| `lockin100.settings.v1` | Preferences, model, API key, custom text |
| `lockin100.history.v1` | Per-session results (last 200) |
| `lockin100.telemetry.v1` | Cumulative per-key, bigram, transition and miss statistics |

Use **Export JSON** on the results screen to download a snapshot, and **Reset stats** to wipe the history and telemetry.

---

## Tech notes

- **One file, ~0 dependencies.** All CSS and JS are inlined in `index.html`.
- Fonts load from Google Fonts; the app degrades gracefully to system monospace/UI fonts offline.
- Rendering is plain DOM with a `requestAnimationFrame` loop for stats, pacer and caret.
- Charts are drawn by hand on `<canvas>` — no charting library.
- Sound is generated with oscillators and filtered noise buffers via the Web Audio API.
- Telemetry is computed live and persisted on completion.

```
LockIn100/
├── index.html        # the entire application (web)
├── README.md
└── app/              # optional native macOS wrapper
    ├── main.swift    #   WKWebView shell + loopback asset server
    ├── Info.plist    #   bundle metadata
    ├── AppIcon.png   #   icon source
    └── build.sh      #   compiles dist/LockIn100.app
```

The web app is still one self-contained file — the `app/` folder is a thin, optional shell around it.

---

## Browser support

Modern Chromium, Firefox and Safari (desktop). Audio requires a user gesture to unlock, which happens on your first click. The app is designed for desktop monitors and laptops; small screens collapse the sidebars.

---

## Roadmap

- [ ] Timed modes (15 / 30 / 60s) and word-count presets
- [ ] Custom word lists and language packs
- [ ] Shareable result cards (image export)
- [ ] Per-language heatmaps

Contributions and forks are welcome — open an issue or a PR.

---

## Acknowledgements

Design and interaction inspiration: **Monkeytype**, **Linear**, **Raycast**. Typing-test conventions (strict word locking, raw vs. net WPM, consistency) follow the Monkeytype school of thought.

## License

MIT. Add a `LICENSE` file if you fork it.
