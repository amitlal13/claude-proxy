#!/usr/bin/env bash
# CMUX UI helper functions — sourced by cc and gemini proxy scripts

CMUX_BIN="${CMUX_BIN:-/Applications/cmux.app/Contents/Resources/bin/cmux}"

# ─── predicates ───────────────────────────────────────────────────────────────

cmux_is_active() {
    [[ -n "${CMUX_WORKSPACE_ID:-}" ]]
}

# ─── workspace / tab controls ─────────────────────────────────────────────────

_cmux() { "$CMUX_BIN" "$@" 2>/dev/null; }

cmux_set_color()       { cmux_is_active && _cmux workspace-action --action set-color       --color "$1"; }
cmux_clear_color()     { cmux_is_active && _cmux workspace-action --action clear-color; }
cmux_set_ws_name()     { cmux_is_active && _cmux workspace-action --action rename          --title "$1"; }
cmux_clear_ws_name()   { cmux_is_active && _cmux workspace-action --action clear-name; }
cmux_set_ws_desc()     { cmux_is_active && _cmux workspace-action --action set-description --description "$1"; }
cmux_clear_ws_desc()   { cmux_is_active && _cmux workspace-action --action clear-description; }
cmux_rename_tab()      { cmux_is_active && _cmux rename-tab "$1"; }
cmux_notify()          { cmux_is_active && _cmux notify --title "$1" --body "$2"; }

# ─── agent UI setup / teardown ────────────────────────────────────────────────

# cmux_setup_agent_ui <agent> <model> <color>
# Example: cmux_setup_agent_ui "Claude" "claude-sonnet-4-6" "Orange"
cmux_setup_agent_ui() {
    local agent="$1" model="$2" color="$3"
    cmux_is_active || return 0

    local icon ws_label
    case "$agent" in
        Claude) icon="⚡" ;;
        Gemini) icon="✦" ;;
        *)      icon="◈" ;;
    esac
    ws_label="${icon} ${agent}"

    _cmux workspace-action --action set-color       --color "$color"
    _cmux workspace-action --action rename          --title "$ws_label"
    _cmux workspace-action --action set-description --description "Model: ${model}  ·  Tokens: —"
    _cmux rename-tab "${icon} ${agent} │ ${model}"
}

# cmux_update_tokens <agent> <model> <in_tokens> <out_tokens>
cmux_update_tokens() {
    local agent="$1" model="$2" in_tok="$3" out_tok="$4"
    cmux_is_active || return 0

    local icon
    case "$agent" in Claude) icon="⚡" ;; Gemini) icon="✦" ;; *) icon="◈" ;; esac

    local fmt_in fmt_out
    fmt_in=$(  python3 -c "n=$in_tok;  print(f'{n/1000:.1f}K' if n>=1000 else str(n))" 2>/dev/null || echo "${in_tok}")
    fmt_out=$( python3 -c "n=$out_tok; print(f'{n/1000:.1f}K' if n>=1000 else str(n))" 2>/dev/null || echo "${out_tok}")

    _cmux workspace-action --action set-description \
        --description "Model: ${model}  ·  ↑${fmt_in} ↓${fmt_out}"
    _cmux rename-tab "${icon} ${agent} │ ${model} │ ↑${fmt_in} ↓${fmt_out}"
}

# cmux_teardown_agent_ui — restore workspace to neutral state
cmux_teardown_agent_ui() {
    cmux_is_active || return 0
    _cmux workspace-action --action clear-color
    _cmux workspace-action --action clear-name
    _cmux workspace-action --action clear-description
    _cmux rename-tab "Terminal"
}
