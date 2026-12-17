#!/bin/bash

EXEC_STORE_RESULTS_PROCESS=$1
PROJECT_ID=$2

# USED FROM API
ORIGIN=$3
EXECUTION_NAME=$4
EXECUTION_FROM=$5
EXECUTION_TYPE=$6

PROJECT_ROOT=$STATIC_CONTENT_PROJECTS/$PROJECT_ID
PROJECT_REPORTS=$PROJECT_ROOT/reports
PROJECT_RESULTS=$PROJECT_ROOT/results
PROJECT_HISTORY_FILE=$PROJECT_ROOT/history.jsonl

if [ "$(ls $PROJECT_REPORTS | wc -l)" != "0" ]; then
    if [ -e "$PROJECT_REPORTS/latest" ]; then
        LAST_REPORT_PATH_DIRECTORY=$(ls -td $PROJECT_REPORTS/* | grep -wv $PROJECT_REPORTS/latest | head -1)
    else
        LAST_REPORT_PATH_DIRECTORY=$(ls -td $PROJECT_REPORTS/* | head -1)
    fi
fi

LAST_REPORT_DIRECTORY=$(basename -- "$LAST_REPORT_PATH_DIRECTORY")

if [ ! -d "$PROJECT_RESULTS" ]; then
    echo "Creating results directory for PROJECT_ID: $PROJECT_ID"
    mkdir -p $PROJECT_RESULTS
fi

EXECUTOR_PATH=$PROJECT_RESULTS/$EXECUTOR_FILENAME

echo "Creating $EXECUTOR_FILENAME for PROJECT_ID: $PROJECT_ID"
if [[ "$LAST_REPORT_DIRECTORY" != "latest" ]]; then
    BUILD_ORDER=$(($LAST_REPORT_DIRECTORY + 1))

    if [ -z "$EXECUTION_NAME" ]; then
        EXECUTION_NAME='Automatic Execution'
    fi

    if [ -z "$EXECUTION_TYPE" ]; then
        EXECUTION_TYPE='another'
    fi

EXECUTOR_JSON=$(cat <<EOF
{
    "reportName": "$PROJECT_ID",
    "buildName": "$PROJECT_ID #$BUILD_ORDER",
    "buildOrder": "$BUILD_ORDER",
    "name": "$EXECUTION_NAME",
    "reportUrl": "../$BUILD_ORDER/index.html",
    "buildUrl": "$EXECUTION_FROM",
    "type": "$EXECUTION_TYPE"
}
EOF
)
    if [[ "$EXEC_STORE_RESULTS_PROCESS" == "1" ]]; then
        echo $EXECUTOR_JSON > $EXECUTOR_PATH
    else
        echo '' > $EXECUTOR_PATH
    fi
else
    echo '' > $EXECUTOR_PATH
fi

echo "Generating report for PROJECT_ID: $PROJECT_ID"
rm -rf $PROJECT_REPORTS/latest/*

# Allure 3 persists trend/history in a single jsonl file per project
if [ "$KEEP_HISTORY" == "TRUE" ] || [ "$KEEP_HISTORY" == "true" ] || [ "$KEEP_HISTORY" == "1" ]; then
    HISTORY_ARGS="--history-path $PROJECT_HISTORY_FILE"
else
    HISTORY_ARGS=""
    rm -f $PROJECT_HISTORY_FILE
fi

# Allure >= 3.4 resolves the results argument as a glob pattern, which does not
# follow symlinked directories (e.g. the default project's results -> /app/allure-results)
RESOLVED_PROJECT_RESULTS=$(readlink -f "$PROJECT_RESULTS")

allure awesome \
    --report-name "$PROJECT_ID" \
    --report-language en \
    $HISTORY_ARGS \
    -o $PROJECT_REPORTS/latest \
    "$RESOLVED_PROJECT_RESULTS"

# Keep only the last N history entries (max lookback reports)
if [ -n "$HISTORY_ARGS" ] && [ -f "$PROJECT_HISTORY_FILE" ]; then
    LIMIT=30
    if echo "$KEEP_HISTORY_LATEST" | grep -E -q '^[0-9]+$'; then
        LIMIT=$KEEP_HISTORY_LATEST
    fi
    tail -n "$LIMIT" "$PROJECT_HISTORY_FILE" > "$PROJECT_HISTORY_FILE.tmp" && \
        mv "$PROJECT_HISTORY_FILE.tmp" "$PROJECT_HISTORY_FILE"
fi

# Strip Google Analytics tracking injected by the awesome plugin
if [ -f "$PROJECT_REPORTS/latest/index.html" ]; then
    # Remove the gtag loader and the whole inline gtag <script> block (the config object spans multiple lines)
    perl -0pi -e 's{<script[^>]*googletagmanager\.com/gtag/js[^>]*>\s*</script>\s*}{}g; s{<script>(?:(?!</script>).)*?window\.dataLayer(?:(?!</script>).)*?</script>\s*}{}gs' \
        $PROJECT_REPORTS/latest/index.html
fi

# Deduplicate the static report assets (content-hashed JS/CSS chunks, ~2.7 MB per report)
# by hardlinking them to identical files of already existing reports. Hardlinks keep every
# report self-contained: removing a report never breaks another one, and stored reports
# survive container re-creation and Allure upgrades. Falls back to a plain copy if the
# filesystem does not support hardlinks.
if [ "$OPTIMIZE_STORAGE" == "1" ] ; then
    REPORT_DIR=$PROJECT_REPORTS/latest
    find "$REPORT_DIR" -maxdepth 1 -type f -regextype posix-extended -regex '.*-[0-9a-f]{16,}\.[a-zA-Z0-9.]+' | while read -r ASSET; do
        ASSET_NAME=$(basename -- "$ASSET")
        for CANDIDATE in "$STATIC_CONTENT_PROJECTS"/*/reports/*/"$ASSET_NAME"; do
            [ -f "$CANDIDATE" ] || continue
            [ "$CANDIDATE" = "$ASSET" ] && continue
            [ "$CANDIDATE" -ef "$ASSET" ] && break
            if cmp -s "$CANDIDATE" "$ASSET"; then
                ln -f "$CANDIDATE" "$ASSET" 2>/dev/null || true
                break
            fi
        done
    done
fi

if [ "$KEEP_HISTORY" == "TRUE" ] || [ "$KEEP_HISTORY" == "true" ] || [ "$KEEP_HISTORY" == "1" ] ; then
    if [[ "$EXEC_STORE_RESULTS_PROCESS" == "1" ]]; then
        $ROOT/storeAllureReport.sh $PROJECT_ID $BUILD_ORDER
    fi
fi

$ROOT/keepAllureLatestHistory.sh $PROJECT_ID
