"""Build 补丁/TF6-汉化.tfpatch: gzip of
   b'TF6P1' + src_sha256(32) + dst_sha256(32) + size(u64) + records [offset u64, length u32, bytes]..."""
import gzip, hashlib, struct, sys
src, dst, out = sys.argv[1:4]
CH = 1 << 20
def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(CH), b''): h.update(b)
    return h.digest()
size = __import__('os').path.getsize(dst)
assert size == __import__('os').path.getsize(src)
recs, total = [], 0
with open(src, 'rb') as a, open(dst, 'rb') as b:
    off = 0
    while True:
        x, y = a.read(CH), b.read(CH)
        if not y: break
        if x != y:
            i, n = 0, len(y)
            while i < n:
                if x[i] == y[i]: i += 1; continue
                j = i
                while j < n and (x[j] != y[j] or x[j:j+64] != y[j:j+64]): j += 1
                recs.append((off + i, y[i:j])); total += j - i; i = j
        off += len(y)
with gzip.open(out, 'wb', 9) as g:
    g.write(b'TF6P1' + sha(src) + sha(dst) + struct.pack('<Q', size))
    for o, d in recs:
        g.write(struct.pack('<QI', o, len(d))); g.write(d)
print(len(recs), 'records', total, 'bytes changed')
print('src', sha(src).hex()); print('dst', sha(dst).hex())
