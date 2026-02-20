#!/usr/bin/env bash
#
# Setup one app in two locations so root's copy and a normal user's copy
# are isolated (one user cannot view/use the other's).
#
# Usage (run with sudo):
#   sudo ./setup_dual_app_install.sh [OPTIONS]
#
# Options:
#   --app-source PATH    Directory or file of the app to copy (default: current dir)
#   --root-dir PATH      Where to install root's copy (default: /opt/myapp-root)
#   --user-dir PATH      Where to install the normal user's copy (default: /home/USERNAME/myapp)
#   --username NAME      Normal user who gets the second copy (default: first non-root user in /home)
#
# Example:
#   sudo ./setup_dual_app_install.sh --app-source /path/to/myapp --username alice
#

set -e

# Defaults
APP_SOURCE=""
ROOT_DIR="/opt/myapp-root"
USER_DIR=""
USERNAME=""

# Parse arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    --app-source)   APP_SOURCE="$2"; shift 2 ;;
    --root-dir)     ROOT_DIR="$2";   shift 2 ;;
    --user-dir)     USER_DIR="$2";   shift 2 ;;
    --username)     USERNAME="$2";   shift 2 ;;
    -h|--help)
      head -22 "$0" | tail -20
      exit 0
      ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

# Must run as root
if [[ $(id -u) -ne 0 ]]; then
  echo "Run this script with sudo." >&2
  exit 1
fi

# Default app source to current directory
if [[ -z "$APP_SOURCE" ]]; then
  APP_SOURCE="$(pwd)"
fi
if [[ ! -e "$APP_SOURCE" ]]; then
  echo "App source does not exist: $APP_SOURCE" >&2
  exit 1
fi

# Default username: first non-root user with a home in /home
if [[ -z "$USERNAME" ]]; then
  for u in /home/*; do
    if [[ -d "$u" ]]; then
      USERNAME="$(basename "$u")"
      break
    fi
  done
fi
if [[ -z "$USERNAME" ]]; then
  echo "Could not detect a normal user. Use --username YOUR_USER" >&2
  exit 1
fi

# Default user dir: that user's home + myapp
if [[ -z "$USER_DIR" ]]; then
  USER_DIR="/home/$USERNAME/myapp"
fi

# Resolve source to absolute path
APP_SOURCE="$(realpath "$APP_SOURCE")"
ROOT_DIR="$(realpath -m "$ROOT_DIR")"
USER_DIR="$(realpath -m "$USER_DIR")"

echo "=== Dual app install setup ==="
echo "App source:  $APP_SOURCE"
echo "Root copy:   $ROOT_DIR (owner: root)"
echo "User copy:   $USER_DIR (owner: $USERNAME)"
echo ""

# --- Root's copy ---
echo "[1/4] Creating root install directory: $ROOT_DIR"
mkdir -p "$ROOT_DIR"
if [[ -d "$APP_SOURCE" ]]; then
  cp -a "$APP_SOURCE"/* "$ROOT_DIR/" 2>/dev/null || cp -r "$APP_SOURCE"/* "$ROOT_DIR/"
else
  cp -a "$APP_SOURCE" "$ROOT_DIR/"
fi

echo "[2/4] Restricting root copy to root only (chown root, chmod 700)"
chown -R root:root "$ROOT_DIR"
chmod -R 700 "$ROOT_DIR"

# --- User's copy ---
echo "[3/4] Creating user install directory: $USER_DIR"
mkdir -p "$USER_DIR"
if [[ -d "$APP_SOURCE" ]]; then
  cp -a "$APP_SOURCE"/* "$USER_DIR/" 2>/dev/null || cp -r "$APP_SOURCE"/* "$USER_DIR/"
else
  cp -a "$APP_SOURCE" "$USER_DIR/"
fi

echo "[4/4] Restricting user copy to $USERNAME only (chown $USERNAME, chmod 700)"
chown -R "$USERNAME:$USERNAME" "$USER_DIR"
chmod -R 700 "$USER_DIR"

echo ""
echo "Done. Usage:"
echo "  As root:  run from $ROOT_DIR (e.g. ./main.py or ./bin/app)"
echo "  As $USERNAME: run from $USER_DIR (e.g. ./main.py or ./bin/app)"
echo ""
echo "Neither user can list or access the other's directory."
