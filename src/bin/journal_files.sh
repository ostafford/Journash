#!/bin/zsh

# ===========================================
# Journash - Coding Journal CLI
# Finding journal files and working out their dates
# ===========================================

# zsh's own date parsing behaves the same on macOS and Linux
zmodload zsh/datetime

# Filled in by load_journal_files
typeset -ga JOURNAL_FILES       # Paths, oldest first (undated files come first)
typeset -gA JOURNAL_FILE_DATES  # Path -> YYYY-MM-DD, or empty if undated

# Work out a journal file's date from its name
# Usage: journal_file_date <file_path>
# Tries JOURNAL_FILE_FORMAT, then the default format, so entries saved
# before the setting was changed are still found.
# Returns: 0 and prints YYYY-MM-DD, or 1 if the name is not a date
function journal_file_date() {
  local name="${1:t}" format epoch check iso

  for format in "${JOURNAL_FILE_FORMAT:-%d-%m-%Y.md}" "%d-%m-%Y.md"; do
    strftime -r -s epoch "$format" "$name" 2>/dev/null || continue
    # Converting back must give the same name (rejects dates like 31-02-2025)
    strftime -s check "$format" "$epoch"
    [[ "$check" == "$name" ]] || continue
    strftime -s iso "%Y-%m-%d" "$epoch"
    print -r -- "$iso"
    return 0
  done

  return 1
}

# Find all journal files, sorted by date
# Usage: load_journal_files
# Sets: JOURNAL_FILES and JOURNAL_FILE_DATES
# Returns: 0 if any files were found, 1 if not
function load_journal_files() {
  local file iso
  local -a keyed

  JOURNAL_FILES=()
  JOURNAL_FILE_DATES=()

  for file in "$DATA_DIR"/*(N.); do
    iso=$(journal_file_date "$file")
    # Skip files that are neither dated nor markdown
    [[ -n "$iso" || "$file" == *.md ]] || continue
    JOURNAL_FILE_DATES[$file]="$iso"
    keyed+=("${iso:-0000-00-00}/$file")
  done

  # YYYY-MM-DD sorts chronologically as text
  for file in "${(@o)keyed}"; do
    JOURNAL_FILES+=("${file#*/}")
  done

  [[ ${#JOURNAL_FILES[@]} -gt 0 ]]
}

# Name to show for a journal file: DD-MM-YYYY, or the file name if undated
# Usage: journal_file_label <file_path>
function journal_file_label() {
  local iso="${JOURNAL_FILE_DATES[$1]}"

  if [[ -n "$iso" ]]; then
    print -r -- "${iso:8:2}-${iso:5:2}-${iso:0:4}"
  else
    print -r -- "${1:t:r}"
  fi
}

# Count the entries in a journal file
# Usage: count_entries <file_path>
function count_entries() {
  # grep prints 0 but exits 1 when nothing matches
  grep -c "^## Coding Session" "$1" || true
}
