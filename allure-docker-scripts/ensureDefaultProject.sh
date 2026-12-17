#!/bin/bash

# Mounting an empty directory/volume on /app/projects hides the default project baked
# into the image. Re-create its structure on startup (idempotent, keeps existing data).
if ! mkdir -p "$DEFAULT_PROJECT_REPORTS/latest" 2>/dev/null; then
    echo "WARNING: Unable to create default project in $DEFAULT_PROJECT_ROOT (check volume permissions for UID $(id -u))"
    exit 0
fi

if [ ! -e "$DEFAULT_PROJECT_RESULTS" ] && [ ! -L "$DEFAULT_PROJECT_RESULTS" ]; then
    echo "Creating default project results link: $DEFAULT_PROJECT_RESULTS -> $RESULTS_DIRECTORY"
    ln -sfn "$RESULTS_DIRECTORY" "$DEFAULT_PROJECT_RESULTS"
fi
