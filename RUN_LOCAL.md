# 🚀 Run Astra Lumen II Locally

One-click bootstrap for the cinematic 3D portfolio. Just run the script for your OS.

## macOS / Linux

```bash
chmod +x run-local.sh   # one time only
./run-local.sh
```

Open **http://localhost:3000**.

## Windows

Double-click `run-local.bat` **or** in PowerShell / CMD:

```bat
run-local.bat
```

Open **http://localhost:3000**.

---

## Optional: include the backend

Needs **Python 3.10+** and **MongoDB on `localhost:27017`** (or run `docker run -d -p 27017:27017 mongo:7`).

```bash
./run-local.sh --full          # macOS/Linux
run-local.bat --full           # Windows
```

---

## What the script does

1. Checks Node ≥ 20 and yarn (auto-installs yarn via npm if missing).
2. `yarn install --ignore-engines` in `/frontend`.
3. Applies the R3F dev-mode patch via `frontend/scripts/patch-r3f.js` (idempotent).
4. Creates `frontend/.env` if missing.
5. (`--full` only) Creates Python venv, installs `backend/requirements.txt`, creates `backend/.env`, starts uvicorn on `:8001`.
6. Starts the React dev server on `:3000`.

Press **Ctrl+C** to stop. On `--full` runs the script also stops the backend on exit.

---

## Easter egg

Once the page loads:

- **Konami code:** `↑ ↑ ↓ ↓ ← → ← → B A`
- Or just type **`ASTRA`** anywhere on the page.

Launches **PROTOCOL: TARGET LOCK**, a 30-second holographic shooter mini-game. 🎯

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `permission denied: ./run-local.sh` | `chmod +x run-local.sh` |
| Port 3000 in use | `PORT=3001 yarn start` (or close the other process) |
| Black screen after launch | Open DevTools console; usually means the patch didn't apply. Re-run the script — the patch step is idempotent. |
| Page shows red error overlay flicker on first load | That's the dev-mode debug-prop quirk; it auto-recovers and is suppressed in production builds. |
| `yarn install` complains about Node engines | The `--ignore-engines` flag in the script handles this. If you ran `yarn` manually, retry with `yarn install --ignore-engines`. |
| `MongoDB connection refused` (in `--full` mode) | Start MongoDB or `docker run -d -p 27017:27017 mongo:7` |
