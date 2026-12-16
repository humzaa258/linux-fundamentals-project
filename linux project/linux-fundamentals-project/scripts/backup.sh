#!/bin/bash
# =====================================================================
# backup.sh - makes a timestamped backup of the website folder.
#
# What it does:
#   1. Packs the site/ folder into ~/backups/site-backup-YYYYMMDD-HHMMSS.tar.gz
#   2. Checks that the new archive can be read (is not broken).
#   3. Keeps only the newest 3 backups and deletes older ones.
#
# Usage:
#   ./backup.sh                     # backs up the project's site/ folder
#   ./backup.sh /path/to/folder     # backs up another folder
#
# Exit codes:
#   0 = backup created (and old backups cleaned up)
#   1 = wrong usage or source folder missing / not readable
#   2 = could not create the backup folder or the archive
#   3 = archive created but it is broken (failed verification)
# =====================================================================

set -u
set -o pipefail

# ---------- settings ----------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

SOURCE_DIR="${1:-$PROJECT_DIR/site}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/backups}"
KEEP=3                                                # how many backups to keep
TIMESTAMP="$(date '+%Y%m%d-%H%M%S')"
ARCHIVE="$BACKUP_DIR/site-backup-$TIMESTAMP.tar.gz"

die() {
    echo "ERROR: $2" >&2
    exit "$1"
}

# ---------- input validation ----------
[ "$#" -le 1 ]      || die 1 "too many arguments. Usage: $0 [FOLDER_TO_BACKUP]"
[ -d "$SOURCE_DIR" ] || die 1 "source folder '$SOURCE_DIR' does not exist"
[ -r "$SOURCE_DIR" ] || die 1 "source folder '$SOURCE_DIR' is not readable"
command -v tar >/dev/null 2>&1 || die 1 "tar is not installed"

# turn the source into an absolute path, so tar -C works correctly
SOURCE_DIR="$(cd "$SOURCE_DIR" && pwd)"

# ---------- create the backup ----------
mkdir -p "$BACKUP_DIR" || die 2 "cannot create backup folder $BACKUP_DIR"

# -c create, -z gzip, -f file name
# -C go into the parent folder first, so the archive contains "site/..." and not the full path
if ! tar -czf "$ARCHIVE" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")"; then
    rm -f "$ARCHIVE"
    die 2 "tar failed - backup NOT created"
fi

# ---------- verify the archive ----------
# tar -t lists the contents; if that fails the archive is broken
if ! tar -tzf "$ARCHIVE" >/dev/null 2>&1; then
    rm -f "$ARCHIVE"
    die 3 "backup archive $ARCHIVE is broken and was deleted"
fi

SIZE="$(du -h "$ARCHIVE" | cut -f1)"
echo "$(date '+%Y-%m-%d %H:%M:%S') | Backup created: $ARCHIVE ($SIZE)"

# ---------- keep only the newest $KEEP backups ----------
# ls -1t lists newest first; tail -n +4 gives everything from the 4th file onwards.
# (ls is safe here because we create these file names ourselves - no spaces.)
# shellcheck disable=SC2012
OLD_BACKUPS="$(ls -1t "$BACKUP_DIR"/site-backup-*.tar.gz 2>/dev/null | tail -n +$((KEEP + 1)))"

if [ -n "$OLD_BACKUPS" ]; then
    while IFS= read -r old; do
        rm -f -- "$old" && echo "Deleted old backup: $old"
    done <<< "$OLD_BACKUPS"
fi

echo "Backups kept in $BACKUP_DIR:"
ls -1t "$BACKUP_DIR"/site-backup-*.tar.gz
exit 0
