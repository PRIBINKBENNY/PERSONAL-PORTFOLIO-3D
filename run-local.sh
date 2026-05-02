#!/usr/bin/env bash
# ---------------------------------------------------------------------------
#  Astra Lumen II — Local Dev Bootstrap (macOS / Linux)
# ---------------------------------------------------------------------------
#  One-click install + patch + start. Frontend-only by default.
#  Pass --full to also start the FastAPI backend (requires Python + MongoDB).
# ---------------------------------------------------------------------------
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
cd "$ROOT_DIR"

FULL=0
for arg in "$@"; do
  case "$arg" in
    --full|-f)  FULL=1 ;;
    --help|-h)
      cat <<EOF
Usage: ./run-local.sh [--full]

  (no args)   Frontend-only — fastest, no Python/MongoDB needed.
  --full      Also start the FastAPI backend (needs Python 3.10+ and MongoDB on :27017).
  --help      Show this help.
EOF
      exit 0 ;;
  esac
done

# ----- pretty printing ----------------------------------------------------
C_DIM='\033[2m'; C_CYAN='\033[36m'; C_GRN='\033[32m'; C_YEL='\033[33m'; C_RED='\033[31m'; C_OFF='\033[0m'
step() { echo -e "\n${C_CYAN}▶${C_OFF} ${C_GRN}$1${C_OFF}"; }
warn() { echo -e "${C_YEL}⚠${C_OFF}  $1"; }
fail() { echo -e "${C_RED}✗${C_OFF}  $1" >&2; exit 1; }

# ----- prerequisite checks ------------------------------------------------
step "Checking prerequisites"
command -v node >/dev/null 2>&1 || fail "Node.js not found. Install Node 20.x or 22.x from https://nodejs.org"
command -v yarn >/dev/null 2>&1 || { warn "yarn not found — installing globally with npm"; npm install -g yarn; }

NODE_MAJOR=$(node -p "process.versions.node.split('.')[0]")
if [ "$NODE_MAJOR" -lt 20 ]; then
  fail "Node $NODE_MAJOR is too old. Need >= 20. Upgrade at https://nodejs.org"
fi
echo -e "  ${C_DIM}node $(node -v) · yarn $(yarn -v)${C_OFF}"

if [ "$FULL" -eq 1 ]; then
  command -v python3 >/dev/null 2>&1 || fail "python3 not found (needed for --full)."
  echo -e "  ${C_DIM}python $(python3 --version)${C_OFF}"
fi

# ----- frontend setup -----------------------------------------------------
step "Installing frontend dependencies (yarn)"
cd "$ROOT_DIR/frontend"
yarn install --ignore-engines

step "Applying R3F dev-mode patch"
node scripts/patch-r3f.js

step "Ensuring frontend/.env exists"
if [ ! -f .env ]; then
  echo "REACT_APP_BACKEND_URL=http://localhost:8001" > .env
  echo -e "  ${C_DIM}created frontend/.env${C_OFF}"
else
  echo -e "  ${C_DIM}frontend/.env already present — leaving it alone${C_OFF}"
fi

cd "$ROOT_DIR"

# ----- backend setup (optional) ------------------------------------------
if [ "$FULL" -eq 1 ]; then
  step "Setting up backend virtualenv"
  cd "$ROOT_DIR/backend"
  if [ ! -d venv ]; then
    python3 -m venv venv
    echo -e "  ${C_DIM}created backend/venv${C_OFF}"
  fi
  # shellcheck disable=SC1091
  source venv/bin/activate
  pip install --upgrade pip >/dev/null
  pip install -r requirements.txt

  if [ ! -f .env ]; then
    cat > .env <<'EOF'
MONGO_URL=mongodb://localhost:27017
DB_NAME=astra_portfolio
CORS_ORIGINS=*
EOF
    echo -e "  ${C_DIM}created backend/.env${C_OFF}"
  fi

  step "Starting backend (uvicorn) on http://localhost:8001"
  uvicorn server:app --host 0.0.0.0 --port 8001 --reload &
  BACKEND_PID=$!
  cd "$ROOT_DIR"
  trap 'echo; warn "shutting down backend (pid $BACKEND_PID)"; kill $BACKEND_PID 2>/dev/null || true' EXIT INT TERM
  sleep 2
fi

# ----- launch frontend ---------------------------------------------------
step "Starting frontend (craco) on http://localhost:3000"
echo -e "  ${C_DIM}press Ctrl+C to stop${C_OFF}\n"
cd "$ROOT_DIR/frontend"
exec yarn start
