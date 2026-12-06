#!/bin/sh
set -e

echo "=== Starting Track_me Application Server ==="
exec node dist/src/server.js
