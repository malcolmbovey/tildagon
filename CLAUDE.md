# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository purpose

This repository is a personal environment-bootstrap repo for developing on the
EMF Camp Tildagon badge for EMF Camp 2026. It currently contains a single
file, `setup.sh`, which prepares an Ubuntu/Debian machine for badge firmware
development. It does not contain the badge software itself — the upstream
repo (still named `badge-2024-software`; EMF hasn't renamed it for 2026 yet)
is cloned separately, see below.

## setup.sh

`setup.sh` is a one-shot provisioning script (`set -e`, apt + pip based). Running it:

1. Updates apt and installs system packages needed to build/run the badge
   toolchain: `git`, `python3`, `python3-pip`, `python3-venv`, `pipenv`,
   `build-essential`, `libsdl2-dev`, `libgl1-mesa-dev`, `libglib2.0-dev`,
   `libusb-1.0-0`, `pkg-config`, `curl`.
2. Installs Python tooling into the user site via
   `pip install --user --break-system-packages`: `mpremote` (MicroPython
   remote control, used to talk to the badge over USB), `ruff` (linting),
   `pre-commit`, and `ipython`.
3. Ensures `~/.local/bin` is on `PATH` via `~/.bashrc`.
4. Prints the next steps for actually getting the badge software, since that
   code does not live in this repo:
   ```
   git clone --recursive https://github.com/emfcamp/badge-2024-software.git
   cd badge-2024-software
   pipenv install
   pipenv shell
   ```

Run it with `./setup.sh` (it uses `sudo` internally for apt operations).

## Working in this repo

- When asked to change environment setup (add a package, change a tool
  version, etc.), the only file to edit is `setup.sh`.
- The actual badge application code (MicroPython apps, drivers, hardware
  abstraction layer) lives in the separate `emfcamp/badge-2024-software`
  repo cloned by step 4 above — it is not part of this repository's tree.
  On this machine it's checked out as a sibling at
  `~/GitRepos/badge-2024-software`. If asked to work on badge firmware/apps
  rather than the dev environment, look there rather than assuming the code
  is in this repo.

## Badge software checkout (`~/GitRepos/badge-2024-software`)

- Firmware/app code lives under `modules/` (frozen into firmware) and
  `sim/apps/` (user-installable apps, also what the desktop simulator loads).
  Every app is a package with `__init__.py` (re-exporting the App class),
  `app.py`, and `metadata.json` (`callable`, `name`, `category`, `path`,
  `hidden`) — see `sim/apps/unixtime` or `sim/apps/example` for the minimal
  pattern. Apps subclass `app.App` (`modules/app.py`): override `update(delta)`
  (return `True` to trigger a redraw), `draw(ctx)`, and optionally
  `background_task()` for work that should run whether or not the app is
  focused.
- Networking: `import requests` (the real `requests` package in the desktop
  sim; MicroPython-lib's `requests`, frozen in via `tildagon/manifest.py`, on
  real firmware). Blocking calls should go through
  `async_helpers.unblock(requests.get, periodic_async_fn, url, ...)` so they
  run on a thread without blocking the render loop (see `modules/system/ota/ota.py`
  for the canonical usage). Use `wifi.status()` / `wifi.connect()` /
  `await wifi.async_wait()` (`modules/wifi.py`) for connectivity — the
  simulator's fake `network.WLAN` always reports connected, so `wifi.connect()`
  is never actually exercised under sim.
- Per-app secrets/config: some apps (e.g. `sim/apps/tfl_bus_times`) read a
  gitignored `.env` file next to `app.py` (path via
  `os.path.dirname(os.path.abspath(__file__))`) with a tracked `.env.example`
  documenting the keys. There's no dotenv dependency available in MicroPython,
  so parsing is a few hand-rolled lines, not a library.
- Simulator: `cd sim && pipenv install && pipenv run python run.py` per
  `sim/README.md` (pinned to Python 3.10). A pre-existing top-level `.venv`
  (Python 3.12, via `uv`/`pyproject.toml`) with pygame/requests/wasmtime also
  works: `.venv/bin/python sim/run.py`. `sim/apps/` is mounted as the
  simulated `/apps` dir, so new apps dropped there are picked up by the normal
  launcher menu without extra wiring.
  - `run.py`'s `--override_app module.Class` shortcut (bypass the launcher menu
    and boot straight into one app) is currently broken for any app that
    imports `asyncio` at module scope, at least under the Python 3.12 `.venv`:
    it calls `replace_launcher()` (which imports the app module) *before*
    `import main`, so `system.eventbus`/`system.scheduler`'s circular import
    and a `modules/lib/typing.py` shadowing issue haven't been resolved yet by
    the safe import order `main.py` normally uses. Booting normally (no
    override) and navigating the launcher works fine, since `main.py` imports
    `system.scheduler` first.
