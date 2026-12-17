#!/bin/bash

PROJECT_ID=$1
BUILD_ORDER=$2
PROJECT_REPORTS_DIRECTORY=$STATIC_CONTENT_PROJECTS/$PROJECT_ID/reports
PROJECT_LATEST_REPORT=$PROJECT_REPORTS_DIRECTORY/latest

if [ "$(ls -A $PROJECT_LATEST_REPORT | wc -l)" != "0" ]; then
    echo "Storing report history for PROJECT_ID: $PROJECT_ID"
    NEW_REPORT_DIRECTORY=$PROJECT_REPORTS_DIRECTORY/$BUILD_ORDER
    mkdir -p $NEW_REPORT_DIRECTORY
    if [ "$OPTIMIZE_STORAGE" == "1" ] ; then
        # Hardlink instead of copy: "latest" is wiped and regenerated on the next run,
        # so the stored report keeps its own files while sharing unchanged ones.
        cp --recursive --link $PROJECT_LATEST_REPORT/* $NEW_REPORT_DIRECTORY/ 2>/dev/null || \
            cp --recursive --preserve=timestamps $PROJECT_LATEST_REPORT/* $NEW_REPORT_DIRECTORY/
    else
        cp --recursive --preserve=timestamps $PROJECT_LATEST_REPORT/* $NEW_REPORT_DIRECTORY/
    fi
    echo "BUILD_ORDER:$BUILD_ORDER"
fi
