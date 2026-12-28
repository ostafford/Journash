#!/bin/zsh

# ===========================================
# Journash - Coding Journal CLI
# Shell commands, sourced from ~/.zshrc
# ===========================================

# Usage: journash [COMMAND]
function journash() {
  "$HOME/.coding_journal/bin/journal_main.sh" "$@"
}

# Open a terminal window that prompts for a journal entry
# Usage: _journash_open_terminal <terminal> <script>
# Returns: 0 if a window was opened, non-zero if not
function _journash_open_terminal() {
  local terminal="$1" script="$2"
  # Leaves a usable shell open once the entry is finished
  local keep_open='"$1" --post-ide; exec zsh'

  if [[ "$OSTYPE" == darwin* ]]; then
    local command="${(qq)script} --post-ide"
    if [[ "$terminal" == "iterm" ]]; then
      osascript - "$command" > /dev/null << 'EOF'
on run argv
  set journalCommand to item 1 of argv
  tell application "iTerm"
    create window with default profile
    tell current session of current window
      write text journalCommand
    end tell
  end tell
end run
EOF
    else
      # Terminal.app is always available, so use it for any other value
      osascript - "$command" > /dev/null << 'EOF'
on run argv
  set journalCommand to item 1 of argv
  tell application "Terminal"
    activate
    do script journalCommand
  end tell
end run
EOF
    fi
    return $?
  fi

  case "$terminal" in
    "gnome-terminal") gnome-terminal -- zsh -c "$keep_open" zsh "$script" ;;
    "konsole")        konsole -e zsh -c "$keep_open" zsh "$script" ;;
    "xterm")          xterm -e zsh -c "$keep_open" zsh "$script" ;;
    *)                x-terminal-emulator -e zsh -c "$keep_open" zsh "$script" ;;
  esac
}

# Launch IDE with automatic journaling on close
# Usage: code_journal [path_to_project]
# Parameters:
#   Optional parameters are passed to the IDE command
# Returns: 0 once the IDE is launching, 1 if the IDE command is missing
function code_journal() {
  emulate -L zsh

  # Runs in a subshell so settings and helpers don't leak into your shell
  (
    journal_dir="$HOME/.coding_journal"
    source "$journal_dir/bin/journal_utils.sh" || exit 1
    IDE_COMMAND="cursor"
    IDE_ARGS="--wait"
    TERMINAL_EMULATOR=""
    AUTO_JOURNAL_ENABLED=true
    if [[ -f "$journal_dir/config/settings.conf" ]]; then
      source "$journal_dir/config/settings.conf"
    fi

    if ! command_exists "$IDE_COMMAND"; then
      log_error "IDE command not found: $IDE_COMMAND. Check IDE_COMMAND in $journal_dir/config/settings.conf"
      exit 1
    fi

    if [[ "$AUTO_JOURNAL_ENABLED" == "true" ]]; then
      echo "IDE launched in background. Journal entry will be prompted when IDE closes."
    else
      echo "IDE launched in background. Auto-journaling is disabled in settings.conf."
    fi

    # Disowned so it keeps running if this terminal is closed
    {
      log_debug "Launching: $IDE_COMMAND $IDE_ARGS $*"
      # ${=...} splits the setting into separate arguments
      "$IDE_COMMAND" ${=IDE_ARGS} "$@"
      log_debug "IDE closed (exit code: $?)"

      if [[ "$AUTO_JOURNAL_ENABLED" == "true" ]]; then
        log_debug "Opening terminal: ${TERMINAL_EMULATOR:-default}"
        if ! _journash_open_terminal "$TERMINAL_EMULATOR" "$journal_dir/bin/journal_main.sh"; then
          log_error "Could not open a terminal window. Check TERMINAL_EMULATOR in settings.conf, or run 'journash' to write your entry."
        fi
      fi
    } &!
  )
}
