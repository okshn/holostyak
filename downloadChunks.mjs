import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import axios from 'axios';
import { Parser as M3U8Parser } from 'm3u8-parser';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

import { episodes } from './episodes.mjs';

for ( const { m3u8Url, tag } of episodes) {
    downloadHLSVideo({ m3u8Url, tag });
}

async function downloadHLSVideo( {m3u8Url, tag }) {
    try {
        if (!m3u8Url) {
            throw new Error('No .m3u8 URL found in the page content.');
        }

        if (!tag) {
            throw new Error('Unique tag should be provided');
        }

        // Step 2: Download the .m3u8 playlist
        const playlistResponse = await axios.get(m3u8Url);

        const parser = new M3U8Parser();
        parser.push(playlistResponse.data);
        parser.end();

        const playlist = parser.manifest;
        const segmentUrls = playlist.segments.map(segment => {
            if (!segment.uri.startsWith('http')) {
                return new URL(segment.uri, m3u8Url).href; // Resolve relative URL
            }
            return segment.uri;
        });

        // Step 3: Download video chunks
        const chunkDir = path.join(__dirname, 'videos', 'video_chunks', tag);
        console.log('chunkDir::',chunkDir);

        fs.mkdirSync(chunkDir, { recursive: true });

        const chunkFiles = [];

        for (let i = 0; i < segmentUrls.length; i++) {
            const segmentUrl = segmentUrls[i];
            const chunkFile = path.join(chunkDir, `chunk_${i}.ts`);

            const response = await axios.get(segmentUrl, { responseType: 'stream' });

            const writer = fs.createWriteStream(chunkFile);

            response.data.pipe(writer);

            await new Promise((resolve, reject) => {
                writer.on('finish', resolve);
                writer.on('error', reject);
            });

            chunkFiles.push(chunkFile);

            console.log(`[${tag}] Downloaded chunk ${i + 1} of ${segmentUrls.length}`);
        }

    } catch (error) {
        console.error('Error:', error.message);
    }
}

