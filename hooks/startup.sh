#!/usr/bin/env bash
# startup.sh — sourced from .zshrc when CMUX opens
#
# Creates an "AI" workspace running `cc` automatically the first time
# CMUX starts a new session. Uses the socket mtime as a session key so
# the workspace is created exactly once per CMUX launch, not on every
# new split or tab.

_cmux_ai_autostart() {
    # Only act inside a live CMUX session
    [[ -n "${CMUX_WORKSPACE_ID:-}" ]] || return

    local cmux_bin="/Applications/cmux.app/Contents/Resources/bin/cmux"
    local sock="$HOME/Library/Application Support/cmux/cmux.sock"

    # Guard: derive a per-launch flag from the socket's creation time
    local sock_mtime
    sock_mtime=$(stat -f %m "$sock" 2>/dev/null) || return
    local flag="/tmp/.cmux-ai-init-${sock_mtime}"

    [[ -f "$flag" ]] && return   # already ran for this CMUX session

    touch "$flag"

    # Skip if an AI workspace is already open
    "$cmux_bin" list-workspaces 2>/dev/null | grep -qi '\bAI\b' && return

    # Create the AI workspace in the background so the shell prompt
    # returns immediately
    {
        sleep 0.8   # let CMUX fully settle after launch
        "$cmux_bin" new-workspace \
            --name "AI" \
            --description "Claude / Gemini proxy" \
            --cwd "$HOME" \
            --command "cc" 2>/dev/null
    } &
}

_cmux_ai_autostart
