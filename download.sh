#!/usr/bin/env bash
# Download a file from data.commoncrawl.org in chunks.
#
# The CDN in front of data.commoncrawl.org refuses any single request for more than 50 GB,
# so files above that size cannot be fetched with a plain curl, wget or aria2c.
# This script asks for the file in ranges of CHUNK_SIZE bytes and appends them to the output.
# Run it again after an interruption: it resumes from the size of the output file.
#
# Usage: bash download.sh URL OUTPUT_FILE
# Example:
#   bash download.sh https://data.commoncrawl.org/projects/web-graph-testing/v1/cc-main-2025-oct-nov-dec-domain-neo4j.dump data/import/neo4j.dump
set -eu

if [ $# -ne 2 ]; then
    echo "Usage: bash download.sh URL OUTPUT_FILE" >&2
    exit 1
fi

url="$1"
out="$2"
chunk_size="${CHUNK_SIZE:-10737418240}"   # 10 GiB, well under the 50 GB limit
max_failures="${MAX_FAILURES:-20}"        # consecutive failed requests before giving up

# The total size comes from the Content-Range header of a 1-byte request:
# a HEAD request fails on files above 50 GB.
size=$(curl -fsS -r 0-0 -o /dev/null -D - "$url" \
    | tr -d '\r' | awk -F/ 'tolower($0) ~ /^content-range:/ {print $2}')
if [ -z "$size" ]; then
    echo "Could not get the size of $url" >&2
    exit 1
fi

mkdir -p "$(dirname "$out")"
failures=0
while :; do
    have=0
    if [ -f "$out" ]; then
        have=$(wc -c < "$out" | tr -d " ")
    fi
    if [ "$have" -ge "$size" ]; then
        break
    fi
    end=$((have + chunk_size - 1))
    if [ "$end" -ge "$size" ]; then
        end=$((size - 1))
    fi
    echo "$(date '+%F %T') $out: bytes $have-$end of $size"
    # No --retry: after a partial transfer, curl would append the same bytes twice.
    # Each loop restarts from the current size of the output file instead.
    if curl -fsS -r "$have-$end" "$url" >> "$out"; then
        failures=0
    else
        failures=$((failures + 1))
        if [ "$failures" -ge "$max_failures" ]; then
            echo "Giving up after $failures failed requests; run the script again to resume." >&2
            exit 1
        fi
        echo "Request failed ($failures/$max_failures), retrying in 30 seconds" >&2
        sleep 30
    fi
done

have=$(wc -c < "$out" | tr -d " ")
if [ "$have" -ne "$size" ]; then
    echo "$out is $have bytes, expected $size" >&2
    exit 1
fi
echo "Done: $out ($size bytes)"
