#!/bin/zsh

# ===========================================
# Journash - Coding Journal CLI
# Zsh integration script
# ===========================================

# Constants
EXIT_SUCCESS=0
EXIT_FAILURE=1

# ===========================================
# Configuration variables
# ===========================================
ZSHRC_FILE="$HOME/.zshrc"
JOURNAL_DIR="$HOME/.coding_journal"
SHELL_SCRIPT="$JOURNAL_DIR/bin/journal_shell.sh"
BLOCK_START="# Journash Integration"
BLOCK_END="# End Journash Integration"

# ===========================================
# Helper Functions
# ===========================================

# Display error message and exit
# Usage: handle_error <message> [exit_code]
# Parameters:
#   message - Error message to display
#   exit_code - Optional exit code, defaults to 1
# Returns: Never returns (exits script)
function handle_error() {
  local message="$1"
  local exit_code="${2:-$EXIT_FAILURE}"
  
  echo "❌ ERROR: $message" >&2
  exit "$exit_code"
}

# Display warning message
# Usage: show_warning <message>
# Parameters:
#   message - Warning message to display
function show_warning() {
  local message="$1"
  echo "⚠️ WARNING: $message"
}

# Display success message
# Usage: show_success <message>
# Parameters:
#   message - Success message to display
function show_success() {
  local message="$1"
  echo "✅ $message"
}

# ===========================================
# Main Functions
# ===========================================

# Check prerequisites for zsh integration
# Usage: check_prerequisites
# Returns: 0 on success, exits on failure
function check_prerequisites() {
  echo "Checking prerequisites for Journash zsh integration..."
  
  # A new zsh user may not have a .zshrc yet
  if [[ ! -f "$ZSHRC_FILE" ]]; then
    echo "Creating $ZSHRC_FILE"
    touch "$ZSHRC_FILE" || handle_error "Failed to create $ZSHRC_FILE."
  fi
  
  # Check if journal script exists
  if [[ ! -f "$SHELL_SCRIPT" ]]; then
    handle_error "Journal script not found at $SHELL_SCRIPT. Please run setup script first."
  fi
  
  return $EXIT_SUCCESS
}

# Remove an existing integration block, so older installs are upgraded
# Usage: remove_old_integration
# Returns: 0 on success, exits on failure
function remove_old_integration() {
  if ! grep -qxF "$BLOCK_START" "$ZSHRC_FILE"; then
    return $EXIT_SUCCESS
  fi
  
  # Without an end marker there is no safe way to tell where the block stops
  if ! awk -v start="$BLOCK_START" -v end="$BLOCK_END" \
    '$0 == start { if (open) exit; open = 1 } $0 == end { open = 0 } END { exit open }' "$ZSHRC_FILE"; then
    handle_error "Found '$BLOCK_START' without '$BLOCK_END' in $ZSHRC_FILE. Please remove the old Journash section by hand, then run setup again."
  fi
  
  local backup="$ZSHRC_FILE.journash.bak"
  cp "$ZSHRC_FILE" "$backup" || handle_error "Failed to back up $ZSHRC_FILE."
  echo "Replacing the existing Journash integration (backup: $backup)"
  
  # Write into the file rather than replacing it, in case it is a symlink
  awk -v start="$BLOCK_START" -v end="$BLOCK_END" \
    '$0 == start { skip = 1 } !skip { print } $0 == end { skip = 0 }' "$backup" > "$ZSHRC_FILE" \
    || handle_error "Failed to update $ZSHRC_FILE. Your original is at $backup."
}

# Install zsh integration
# Usage: install_zsh_integration
# Returns: 0 on success, exits on failure
function install_zsh_integration() {
  echo "Adding Journash integration to $ZSHRC_FILE"
  
  cat >> "$ZSHRC_FILE" << EOF
$BLOCK_START
if [[ -f "\$HOME/.coding_journal/bin/journal_shell.sh" ]]; then
  source "\$HOME/.coding_journal/bin/journal_shell.sh"
fi
$BLOCK_END
EOF

  if [[ $? -ne 0 ]]; then
    handle_error "Failed to update $ZSHRC_FILE with Journash integration."
  fi
  
  show_success "Zsh integration complete!"
  echo "Please restart your terminal or run 'source $ZSHRC_FILE' to apply changes."
  echo "You can now use 'journash' to create journal entries."
  echo "Use 'code_journal' instead of your normal IDE command to enable auto-journaling when the IDE closes."
  
  return $EXIT_SUCCESS
}

# ===========================================
# Main Execution
# ===========================================
echo "🔄 Setting up Journash - Coding Journal CLI..."

# Check prerequisites
check_prerequisites

# Install zsh integration
remove_old_integration
install_zsh_integration

exit $EXIT_SUCCESS
