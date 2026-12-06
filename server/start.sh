#!/bin/sh
set -e

echo "=== Starting HTrack Application Server ==="
exec node dist/src/server.js
