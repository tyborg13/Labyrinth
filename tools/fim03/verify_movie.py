"""Verify that the Godot AVI contains a populated PCM audio stream."""

import struct
import sys
from pathlib import Path


def verify(path: Path) -> bool:
    with path.open("rb") as movie:
        header = movie.read(65536)
        if header[:4] != b"RIFF" or header[8:12] != b"AVI ":
            return False
        stream_start = header.find(b"auds")
        if stream_start < 8 or header[stream_start - 8:stream_start - 4] != b"strh":
            return False

        # AVI 'movi' interleaves picture chunks and PCM '##wb' chunks.
        data_start = header.find(b"movi", stream_start)
        if data_start < 0:
            return False
        movie.seek(data_start + 4)
        while chunk := movie.read(8):
            if len(chunk) != 8:
                return False
            length = struct.unpack_from("<I", chunk, 4)[0]
            if chunk[2:4] == b"wb" and length > 0:
                audio = movie.read(length)
                if len(audio) != length:
                    return False
                if any(audio):
                    return True
                if length % 2:
                    movie.seek(1, 1)
            else:
                movie.seek(length + length % 2, 1)
        return False


if __name__ == "__main__":
    recording = Path(sys.argv[1])
    if not verify(recording):
        sys.exit(f"FIM03 missing or silent AVI audio: {recording}")
    print(f"FIM03 MOVIE AUDIO PASS {recording}")
