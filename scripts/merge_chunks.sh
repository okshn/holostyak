#!/bin/bash

# Script to merge video chunks from all folders in video_chunks into MP4 files

set -e  # Exit on error

# Get the script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Base directory containing chunk folders
VIDEO_CHUNKS_DIR="$PROJECT_ROOT/videos/video_chunks"
OUTPUT_DIR="$PROJECT_ROOT/videos"

# Check if video_chunks directory exists
if [ ! -d "$VIDEO_CHUNKS_DIR" ]; then
    echo "Error: Video chunks directory not found: $VIDEO_CHUNKS_DIR"
    exit 1
fi

# Check if ffmpeg is installed
if ! command -v ffmpeg &> /dev/null; then
    echo "Error: ffmpeg is not installed. Please install it first."
    exit 1
fi

# Ensure output directory exists
mkdir -p "$OUTPUT_DIR"

# Iterate over all subdirectories in video_chunks
for CHUNK_DIR in "$VIDEO_CHUNKS_DIR"/*/; do
    # Skip if not a directory
    [ -d "$CHUNK_DIR" ] || continue
    
    # Get the folder name (basename of the directory)
    FOLDER_NAME=$(basename "$CHUNK_DIR")
    
    # Output file with same name as folder
    OUTPUT_FILE="$OUTPUT_DIR/${FOLDER_NAME}.mp4"
    
    # Skip if output file already exists
    if [ -f "$OUTPUT_FILE" ]; then
        echo "Skipping $FOLDER_NAME: Output file already exists: $OUTPUT_FILE"
        continue
    fi
    
    # Count chunks
    CHUNK_COUNT=$(find "$CHUNK_DIR" -name "chunk_*.ts" -type f | wc -l | tr -d ' ')
    
    if [ "$CHUNK_COUNT" -eq 0 ]; then
        echo "Warning: No chunk files found in $CHUNK_DIR, skipping..."
        continue
    fi
    
    echo ""
    echo "Processing $FOLDER_NAME..."
    echo "Found $CHUNK_COUNT chunk files"
    echo "Merging chunks into: $OUTPUT_FILE"
    
    # Create temporary file list for ffmpeg concat
    CONCAT_FILE=$(mktemp)
    trap "rm -f $CONCAT_FILE" EXIT
    
    # Generate file list, sorted numerically by chunk number
    find "$CHUNK_DIR" -name "chunk_*.ts" -type f | sort -V | while read -r chunk_file; do
        # Escape single quotes and wrap path in quotes for ffmpeg concat format
        echo "file '$chunk_file'" >> "$CONCAT_FILE"
    done
    
    # Merge chunks using ffmpeg concat demuxer
    # Using -c copy for fast, lossless concatenation
    # If codecs differ, we may need to re-encode, but try copy first
    if ffmpeg -f concat -safe 0 -i "$CONCAT_FILE" -c copy "$OUTPUT_FILE" -y 2>&1 | grep -q "Error\|error"; then
        echo "Warning: Copy mode failed for $FOLDER_NAME, trying re-encode..."
        ffmpeg -f concat -safe 0 -i "$CONCAT_FILE" "$OUTPUT_FILE" -y
    fi
    
    echo "Success! Merged video saved to: $OUTPUT_FILE"
done

echo ""
echo "All folders processed!"
