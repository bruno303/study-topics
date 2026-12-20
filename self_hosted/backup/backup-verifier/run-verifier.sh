#!/bin/bash

# Backup Verifier Runner Script
# This script loads environment variables and runs the backup verifier

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load environment variables if .env exists
if [ -f "$SCRIPT_DIR/.env" ]; then
    echo "Loading environment from .env..."
    set -a  # Enable automatic export of variables
    source "$SCRIPT_DIR/.env"
    set +a  # Disable automatic export
fi

# Check if required variables are set
if [ -z "$EMAIL_USER" ] || [ -z "$EMAIL_PASS" ]; then
    echo "❌ Error: EMAIL_USER and EMAIL_PASS must be set"
    echo "   Create .env.local file with your credentials or set environment variables"
    echo "   See .env.example for reference"
    exit 1
fi

# Resolve node explicitly: cron runs with a minimal PATH (/usr/bin:/bin), while
# node is often installed per-user via nvm, so `node` is not on PATH there.
resolve_node () {
    if [ -n "${NODE_BIN:-}" ] && [ -x "$NODE_BIN" ]; then
        echo "$NODE_BIN"
        return 0
    fi
    if command -v node >/dev/null 2>&1; then
        command -v node
        return 0
    fi
    local owner_home candidate
    owner_home=$(getent passwd "$(stat -c %U "$SCRIPT_DIR" 2>/dev/null)" 2>/dev/null | cut -d ':' -f 6)
    for candidate in $(ls -1d "$HOME"/.nvm/versions/node/*/bin/node "$owner_home"/.nvm/versions/node/*/bin/node 2>/dev/null | sort -Vr); do
        if [ -x "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

NODE_BIN=$(resolve_node) || {
    echo "❌ Error: node not found. Set NODE_BIN in .env or install node for the user running the verifier"
    exit 1
}

# Run the verifier with all passed arguments
echo "🔍 Running backup verifier..."
cd "$SCRIPT_DIR"
"$NODE_BIN" verifier.js "$@"
#node verifier.js --test
#node verifier.js --date=2025-10-25
