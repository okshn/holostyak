# Holostyak Video Downloader

A Node.js tool for downloading HLS video streams from M3U8 URLs and merging them into playable MP4 files.

## Overview

### M3U8 URLs

M3U8 (HTTP Live Streaming) is a playlist format used for adaptive video streaming. Instead of downloading a single large video file, videos are split into small segments (chunks) that are listed in an M3U8 playlist file. This allows for:
- **Adaptive bitrate streaming**: Different quality levels based on network conditions
- **Efficient delivery**: Smaller chunks load faster and can be cached
- **Live streaming support**: New chunks can be added to the playlist in real-time

When you have an M3U8 URL, you're essentially getting a playlist that references multiple video segment files (typically `.ts` files) that need to be downloaded and reassembled.

### FFmpeg

FFmpeg is a powerful multimedia framework that can decode, encode, transcode, mux, demux, stream, filter, and play media files. In this project, FFmpeg is used to:
- **Concatenate video chunks**: Merge multiple `.ts` segment files into a single video
- **Convert to MP4**: Create a standard MP4 container format that's widely compatible
- **Handle codecs**: Ensure proper video/audio codec handling during the merge process

## Prerequisites

- **Node.js** (v14 or higher) - [Download](https://nodejs.org/)
- **FFmpeg** - Required for merging video chunks
  - macOS: `brew install ffmpeg`
  - Ubuntu/Debian: `sudo apt-get install ffmpeg`
  - Windows: Download from [ffmpeg.org](https://ffmpeg.org/download.html)

## Installation

1. Clone or download this repository
2. Install dependencies:

```bash
yarn install
```

## Configuration

1. Copy `episodes.example.mjs` to `episodes.mjs`:

```bash
cp episodes.example.mjs episodes.mjs
```

2. Edit `episodes.mjs` and add your M3U8 URLs:

```javascript
export const episodes = [
  {
    tag: 'episode_1',
    m3u8Url: 'https://example.com/path/to/playlist.m3u8'
  },
  {
    tag: 'episode_2',
    m3u8Url: 'https://example.com/path/to/another-playlist.m3u8'
  },
  // Add more episodes...
];
```

**Note**: The `tag` field is used as the folder name for storing chunks and the output filename for the merged MP4 file.

## Usage

### Step 1: Download Video Chunks

Run the download script to fetch all video segments:

```bash
node downloadChunks.mjs
```

This will:
- Parse each M3U8 playlist URL
- Download all video segments (`.ts` files) for each episode
- Save chunks to `videos/video_chunks/{tag}/` directories
- Display progress for each chunk being downloaded

**Example output:**
```
chunkDir:: /path/to/videos/video_chunks/episode_1
[episode_1] Downloaded chunk 1 of 150
[episode_1] Downloaded chunk 2 of 150
...
```

### Step 2: Merge Chunks into MP4

After all chunks are downloaded, merge them into playable MP4 files:

```bash
./scripts/merge_chunks.sh
```

Or if the script isn't executable:

```bash
bash scripts/merge_chunks.sh
```

This script will:
- Find all folders in `videos/video_chunks/`
- For each folder, merge all `chunk_*.ts` files in numerical order
- Create `{folder_name}.mp4` in the `videos/` directory
- Skip folders that already have a merged MP4 file

**Example output:**
```
Processing episode_1...
Found 150 chunk files
Merging chunks into: /path/to/videos/episode_1.mp4
Success! Merged video saved to: /path/to/videos/episode_1.mp4

Processing episode_2...
...
```

## Project Structure

```
holostyak/
├── downloadChunks.mjs      # Main script to download video chunks
├── episodes.mjs            # Configuration file with M3U8 URLs (create from episodes.example.mjs)
├── episodes.example.mjs    # Example configuration file
├── package.json            # Node.js dependencies
├── scripts/
│   └── merge_chunks.sh     # Shell script to merge chunks into MP4
└── videos/
    ├── video_chunks/       # Downloaded chunks organized by episode
    │   ├── episode_1/
    │   │   ├── chunk_0.ts
    │   │   ├── chunk_1.ts
    │   │   └── ...
    │   └── episode_2/
    │       └── ...
    └── episode_1.mp4       # Final merged MP4 files
    └── episode_2.mp4
```

## How It Works

1. **Download Process** (`downloadChunks.mjs`):
   - Fetches the M3U8 playlist file
   - Parses the playlist to extract segment URLs
   - Downloads each segment sequentially
   - Saves chunks with sequential numbering (`chunk_0.ts`, `chunk_1.ts`, etc.)

2. **Merge Process** (`scripts/merge_chunks.sh`):
   - Creates a temporary file list of all chunks in order
   - Uses FFmpeg's concat demuxer to merge chunks
   - First attempts fast copy mode (`-c copy`) for lossless merging
   - Falls back to re-encoding if copy mode fails (for codec compatibility)
   - Outputs a single MP4 file ready for playback

## Troubleshooting

### FFmpeg not found
Make sure FFmpeg is installed and available in your PATH. Verify with:
```bash
ffmpeg -version
```

### Merge fails with codec errors
The script automatically falls back to re-encoding if copy mode fails. If you still encounter issues, you may need to check the codec compatibility of your chunks.

### Chunks download but merge fails
Ensure all chunks downloaded successfully. Check that the chunk files are not corrupted and that they're in the correct order.

### Missing episodes.mjs
Create `episodes.mjs` from the example file and add your M3U8 URLs.

## Notes

- Downloaded chunks are stored in `videos/video_chunks/` and can be deleted after successful merging to save space
- The merge script skips folders that already have a merged MP4 file, so you can safely re-run it
- Large videos may take significant time to download and merge
- Ensure you have sufficient disk space for both chunks and final MP4 files