#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<EOF
Usage: $0 -o <output_file> <input_file_1> [input_file_2 ...]

Sequentially decodes space/whitespace-separated hex byte files into raw binary
and merges them into a single output file.

Options:
  -o <output_file>   Path to the merged binary output file (required)
  -h                 Show this help message

Example:
  $0 -o merged.zip serial_20261204_183657.txt serial_20261204_183819.txt
EOF
}

output_file=""

while getopts ":o:h" opt; do
    case "$opt" in
        o)
            output_file="$OPTARG"
            ;;
        h)
            usage
            exit 0
            ;;
        :)
            echo "Error: Option -$OPTARG requires an argument." >&2
            usage >&2
            exit 1
            ;;
        \?)
            echo "Error: Invalid option -$OPTARG." >&2
            usage >&2
            exit 1
            ;;
    esac
done
shift $((OPTIND - 1))

if [[ -z "$output_file" ]]; then
    echo "Error: Output file (-o) is required." >&2
    usage >&2
    exit 1
fi

if [[ "$#" -lt 1 ]]; then
    echo "Error: At least one input file must be specified." >&2
    usage >&2
    exit 1
fi

for f in "$@"; do
    if [[ ! -f "$f" || ! -r "$f" ]]; then
        echo "Error: Input file not readable: $f" >&2
        exit 1
    fi
done

# Ensure parent directory exists
mkdir -p "$(dirname "$output_file")"

# Truncate or create output file cleanly
: > "$output_file"

# Normalize whitespace and validate that all tokens are valid hex bytes
validate_and_stream_hex() {
    local file="$1"
    LC_ALL=C tr -s '[:space:]' '\n' < "$file" | awk '
        NF == 0 { next }
        $0 !~ /^[0-9A-Fa-f]{2}$/ {
            printf "Invalid hex byte \"%s\" in %s (line/token %d)\n", $0, FILENAME, NR > "/dev/stderr"
            exit 1
        }
        { printf "%s", $0 }
    '
}

for input_file in "$@"; do
    hex_stream="$(validate_and_stream_hex "$input_file")"

    # Ensure even number of hex nibbles
    if (( ${#hex_stream} % 2 != 0 )); then
        echo "Error: Odd number of hex characters in $input_file" >&2
        exit 1
    fi

    if command -v xxd >/dev/null 2>&1; then
        printf '%s' "$hex_stream" | xxd -r -p >> "$output_file"
    elif command -v python3 >/dev/null 2>&1; then
        printf '%s' "$hex_stream" | python3 -c 'import sys; sys.stdout.buffer.write(bytes.fromhex(sys.stdin.read()))' >> "$output_file"
    else
        echo "Error: Neither 'xxd' nor 'python3' is available to decode hex." >&2
        exit 1
    fi

    echo "Merged: $input_file"
done

echo "Successfully created: $output_file ($(wc -c < "$output_file") bytes)"