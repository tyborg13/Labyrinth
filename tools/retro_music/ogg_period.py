"""Keep an exact loop period when the native Vorbis encoder pads its last packet."""
from tools.classical_soundtrack_pipeline.common import ogg_crc


def set_final_granule(path, frames):
    """Trim only the logical end of a single Vorbis stream, without re-encoding."""
    data = bytearray(path.read_bytes())
    offset, previous = 0, 0
    while offset + 27 <= len(data):
        if data[offset:offset + 4] != b"OggS":
            break
        header_end = offset + 27 + data[offset + 26]
        page_end = header_end + sum(data[offset + 27:header_end])
        position = int.from_bytes(data[offset + 6:offset + 14], "little", signed=True)
        if data[offset + 5] & 4:
            if page_end != len(data) or not previous < frames <= position:
                raise ValueError(f"Cannot trim final Ogg granule {position} to {frames}: {path}")
            if position != frames:
                data[offset + 6:offset + 14] = frames.to_bytes(8, "little")
                data[offset + 22:offset + 26] = bytes(4)
                data[offset + 22:offset + 26] = ogg_crc(data[offset:page_end]).to_bytes(4, "little")
                path.write_bytes(data)
            return
        if position >= 0:
            previous = position
        offset = page_end
    raise ValueError(f"No final Ogg page: {path}")
