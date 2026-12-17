"""Read and write X4 mesh files (.xmf, "XUMF" version 3).

Layout (little endian):
- header, 64 bytes: magic "XUMF", version (u8), big endian flag (u8), offset of
  the buffer descriptors (u8), reserved (u8), buffer count (u8), descriptor
  size (u8, 188), material count (u8), material entry size (u8, 136), culling
  CW (u8), right hand (u8), vertex count (u32), index count (u32), primitive
  type (u32, 4 = triangle list), then unknown bytes kept as is;
- buffer descriptors, 188 bytes each: type (u32, 30 = index buffer), usage
  index, data offset, compressed flag, unknown u32, format, compressed size,
  item count, item size, section count, 16 unknown bytes, vertex element
  count (u32 at 0x38) and up to 16 vertex elements of 8 bytes (D3D declaration
  type u32, usage u8, usage index u8, 2 pad bytes);
- materials, 136 bytes each: first index (u32), index count (u32), name
  (128 bytes, NUL padded, "library.material");
- buffer data, each one zlib compressed when its flag is set.

Vertex buffers are kept as raw bytes; helpers decode and encode the fields
the mod needs (position, normal, tangent, UV).
"""

import struct
import zlib

HEADER_SIZE = 64
INDEX_BUFFER = 30
# D3DDECLTYPE -> size in bytes
DECL_SIZE = {0: 4, 1: 8, 2: 12, 3: 16, 4: 4, 5: 4, 6: 4, 7: 8, 8: 4, 9: 4, 10: 8,
             11: 4, 12: 8, 13: 4, 14: 4, 15: 4, 16: 8}
# D3DDECLUSAGE
POSITION, NORMAL, TEXCOORD, TANGENT, COLOR = 0, 3, 5, 6, 10


class Buffer:
    def __init__(self, desc, data):
        self.desc = bytearray(desc)   # raw descriptor, rewritten on save
        self.data = bytearray(data)   # uncompressed data

    def _u32(self, offset):
        return struct.unpack_from('<I', self.desc, offset)[0]

    @property
    def type(self):
        return self._u32(0)

    @property
    def compressed(self):
        return self._u32(12) != 0

    @property
    def item_size(self):
        return self._u32(32)

    @property
    def count(self):
        return len(self.data) // self.item_size

    def elements(self):
        """[(decl type, usage, usage index, byte offset in the vertex)]."""
        result, offset = [], 0
        for i in range(self._u32(0x38)):
            decl, usage, index = struct.unpack_from('<IBB', self.desc, 0x3C + 8 * i)
            result.append((decl, usage, index, offset))
            offset += DECL_SIZE[decl]
        return result

    def offset_of(self, usage, index=0):
        for decl, u, i, offset in self.elements():
            if (u, i) == (usage, index):
                return decl, offset
        raise KeyError((usage, index))


class Mesh:
    def __init__(self, path):
        raw = open(path, 'rb').read()
        if raw[:4] != b'XUMF' or raw[4] != 3 or raw[5] != 0:
            raise ValueError('%s: unsupported mesh file' % path)
        self.header = bytearray(raw[:HEADER_SIZE])
        desc_offset, nbuf, desc_size, nmat, mat_size = raw[6], raw[8], raw[9], raw[10], raw[11]
        if desc_offset != HEADER_SIZE or desc_size != 188 or mat_size != 136:
            raise ValueError('%s: unexpected layout' % path)
        mat_offset = HEADER_SIZE + nbuf * desc_size
        data_offset = mat_offset + nmat * mat_size
        self.buffers = []
        for i in range(nbuf):
            desc = raw[HEADER_SIZE + i * desc_size:HEADER_SIZE + (i + 1) * desc_size]
            start, comp, csize = struct.unpack_from('<I', desc, 8)[0], struct.unpack_from('<I', desc, 12)[0], \
                struct.unpack_from('<I', desc, 24)[0]
            data = raw[data_offset + start:data_offset + start + csize]
            self.buffers.append(Buffer(desc, zlib.decompress(data) if comp else data))
        self.materials = []   # [first index, index count, name]
        for i in range(nmat):
            o = mat_offset + i * mat_size
            first, count = struct.unpack_from('<2I', raw, o)
            self.materials.append([first, count, raw[o + 8:o + mat_size].split(b'\0')[0].decode()])

    @property
    def vertices(self):
        return next(b for b in self.buffers if b.type != INDEX_BUFFER)

    @property
    def index_buffer(self):
        return next(b for b in self.buffers if b.type == INDEX_BUFFER)

    def indices(self):
        ib = self.index_buffer
        return list(struct.unpack('<%d%s' % (ib.count, 'H' if ib.item_size == 2 else 'I'), ib.data))

    def set_indices(self, indices):
        ib = self.index_buffer
        if ib.item_size == 2 and max(indices) > 0xFFFF:
            raise ValueError('too many vertices for 16-bit indices')
        ib.data = bytearray(struct.pack('<%d%s' % (len(indices), 'H' if ib.item_size == 2 else 'I'), *indices))

    def save(self, path):
        vb, ib = self.vertices, self.index_buffer
        struct.pack_into('<II', self.header, 14, vb.count, ib.count)
        self.header[10] = len(self.materials)
        blobs, offset = [], 0
        for buf in self.buffers:
            blob = zlib.compress(bytes(buf.data), 9) if buf.compressed else bytes(buf.data)
            struct.pack_into('<I', buf.desc, 8, offset)
            struct.pack_into('<I', buf.desc, 24, len(blob))
            struct.pack_into('<I', buf.desc, 28, buf.count)
            blobs.append(blob)
            offset += len(blob)
        out = bytearray(self.header)
        for buf in self.buffers:
            out += buf.desc
        for first, count, name in self.materials:
            out += struct.pack('<2I', first, count) + name.encode().ljust(128, b'\0')
        for blob in blobs:
            out += blob
        open(path, 'wb').write(out)


def unpack_vector(raw):
    """D3DCOLOR normal / tangent (4 bytes) -> (x, y, z, w) in [-1, 1]."""
    return tuple(b / 127.5 - 1.0 for b in raw)


def pack_vector(vec):
    return bytes(max(0, min(255, round((c + 1.0) * 127.5))) for c in vec)
