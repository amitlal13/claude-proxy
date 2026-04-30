#!/usr/bin/env bash
# install.sh — sets up the Claude Proxy system
#
# Run once: bash ~/amit_projects/claude-proxy/install.sh

set -euo pipefail

PROXY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZSHRC="$HOME/.zshrc"

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; RESET='\033[0m'

log()  { echo -e "${GREEN}✔${RESET}  $*"; }
info() { echo -e "${CYAN}→${RESET}  $*"; }
warn() { echo -e "${YELLOW}⚠${RESET}  $*"; }

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Claude Proxy · CMUX Edition — Installer"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ── 1. make proxy scripts executable ─────────────────────────────────────────
chmod +x "$PROXY_DIR/bin/cc" "$PROXY_DIR/bin/gemini"
log "Set execute bits on bin/cc and bin/gemini"

# ── 2. install GitHub CLI if missing ─────────────────────────────────────────
if ! command -v gh &>/dev/null; then
    info "Installing GitHub CLI via Homebrew…"
    brew install gh
    log "gh installed"
else
    log "gh already installed: $(gh --version | head -1)"
fi

# ── 3. patch .zshrc ──────────────────────────────────────────────────────────
MARKER="# ── claude-proxy ──"
if grep -q "$MARKER" "$ZSHRC" 2>/dev/null; then
    warn ".zshrc already contains claude-proxy block — skipping patch"
else
    cat >> "$ZSHRC" <<EOF

${MARKER}
export CLAUDE_PROXY_DIR="${PROXY_DIR}"
export PATH="\$CLAUDE_PROXY_DIR/bin:\$PATH"

# Aliases: cc → Claude proxy, gemini → Gemini proxy
alias cc="\$CLAUDE_PROXY_DIR/bin/cc"
alias gemini="\$CLAUDE_PROXY_DIR/bin/gemini"

# Auto-create AI workspace when CMUX opens
source "\$CLAUDE_PROXY_DIR/hooks/startup.sh"
# ── /claude-proxy ──
EOF
    log "Patched ~/.zshrc"
fi

# ── 4. GitHub repo setup ──────────────────────────────────────────────────────
cd "$PROXY_DIR"

if [[ ! -d ".git" ]]; then
    git init
    git add .
    git commit -m "feat: initial Claude Proxy with CMUX integration"
    log "Initialized local git repo"
else
    log "Git repo already exists"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  GitHub Setup (run these next steps manually):"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  1. Authenticate with GitHub:"
echo "     gh auth login"
echo ""
echo "  2. Create the repo and push:"
echo "     cd $PROXY_DIR"
echo "     gh repo create claude-proxy --public --source=. --remote=origin --push"
echo ""
echo "  ─ Or push to an existing repo:"
echo "     git remote add origin https://github.com/<your-username>/claude-proxy.git"
echo "     git push -u origin main"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
log "Installation complete!  Restart your shell or run:  source ~/.zshrc"
echo ""
