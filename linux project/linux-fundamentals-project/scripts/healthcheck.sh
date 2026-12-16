#!/bin/bash
# =====================================================================
# healthcheck.sh - checks that the portfolio website is answering.
#
# What it does:
#   1. Uses curl to request /health.txt from the website.
#   2. Reads only the HTTP status code (200 means "OK").
#   3. Writes ONE line with the date and the result into a log file.
#   4. Exits with 0 if the status is 200, otherwise exits with 1.
#
# Usage:
#   ./healthcheck.sh                  # checks http://localhost/health.txt
#   ./healthcheck.sh http://1.2.3.4   # checks another server
#
# Exit codes:
#   0 = website healthy (HTTP 200)
#   1 = website NOT healthy (any other code, or no answer)
#   2 = wrong usage / curl missing / log file not writable
#
# Log file: ~/logs/healthcheck.log  (change with LOG_FILE=/path ./healthcheck.sh)
# =====================================================================

set -u            # stop if we use a variable that was never set
set -o pipefail   # a pipeline fails if any command in it fails

# ---------- settings ----------
BASE_URL="${1:-http://localhost}"                    # first argument, or localhost
BASE_URL="${BASE_URL%/}"                             # remove a trailing "/" if present
URL="${BASE_URL}/health.txt"
LOG_FILE="${LOG_FILE:-$HOME/logs/healthcheck.log}"
TIMEOUT=5                                            # seconds to wait for an answer

# ---------- input validation ----------
if [ "$#" -gt 1 ]; then
    echo "Usage: $0 [BASE_URL]   (example: $0 http://localhost)" >&2
    exit 2
fi

if [[ ! "$BASE_URL" =~ ^https?://[A-Za-z0-9.:-]+$ ]]; then
    echo "ERROR: '$BASE_URL' is not a valid base URL. Use e.g. http://localhost or http://1.2.3.4" >&2
    exit 2
fi

if ! command -v curl >/dev/null 2>&1; then
    echo "ERROR: curl is not installed. Install it with: sudo apt install curl" >&2
    exit 2
fi

# make sure the log folder exists and we can write the log file
if ! mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null || ! touch "$LOG_FILE" 2>/dev/null; then
    echo "ERROR: cannot write to log file $LOG_FILE" >&2
    exit 2
fi

# ---------- the actual check ----------
# -s  silent (no progress bar)
# -o /dev/null  throw away the page body, we only want the status code
# -w '%{http_code}'  print only the HTTP status code
# --max-time  give up after $TIMEOUT seconds
STATUS=$(curl -s -o /dev/null -w '%{http_code}' --max-time "$TIMEOUT" "$URL")
CURL_EXIT=$?
NOW=$(date '+%Y-%m-%d %H:%M:%S')

if [ "$CURL_EXIT" -eq 0 ] && [ "$STATUS" = "200" ]; then
    echo "$NOW | OK   | $URL | HTTP $STATUS" >> "$LOG_FILE"
    echo "OK: $URL answered with HTTP $STATUS"
    exit 0
else
    # status 000 means curl got no HTTP answer at all (container stopped, port closed...)
    echo "$NOW | FAIL | $URL | HTTP $STATUS (curl exit $CURL_EXIT)" >> "$LOG_FILE"
    echo "FAIL: $URL answered with HTTP $STATUS (curl exit code $CURL_EXIT). Is the container running? Try: docker ps" >&2
    exit 1
fi

# This script checks the website health and records the HTTP response.
# Exit code 0 indicates success, while 1 indicates a health check failure.
