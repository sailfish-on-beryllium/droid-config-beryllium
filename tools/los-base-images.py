#!/usr/bin/env python3
"""Turn the LineageOS 17.1 base zip (block-based OTA) into raw ext4 images.

Usage: 45-los-base-images.py <zip> <outdir> <brotli-binary>
Writes <outdir>/{system,vendor}.img and <outdir>/updater-script.
For each partition the zip carries <p>.transfer.list and <p>.new.dat.br.
A full OTA's transfer list writes the new.dat stream, in order, to the block
ranges of its "new" commands; "zero"/"erase" ranges stay zero. The declared
total (line 2) is new + zero blocks (system: 345433 + 7877 = 353310). Any other
command (diff/move/stash) means an incremental OTA and is refused.
"""
import os, subprocess, sys, zipfile

BS = 4096

def ranges(s):
    v = [int(x) for x in s.split(',')]
    assert v[0] == len(v) - 1 and v[0] % 2 == 0, s[:60]
    return list(zip(v[1::2], v[2::2]))

def build(z, p, out, brotli):
    tl = z.read(f'{p}.transfer.list').decode().splitlines()
    ver, total = int(tl[0]), int(tl[1])
    assert ver >= 1, tl[0]
    body = tl[4:] if ver >= 2 else tl[2:]
    dat = os.path.join(out, f'{p}.new.dat')
    with z.open(f'{p}.new.dat.br') as src, open(dat, 'wb') as dst:
        pr = subprocess.Popen([brotli, '-d', '-c'], stdin=subprocess.PIPE, stdout=dst)
        while chunk := src.read(1 << 20):
            pr.stdin.write(chunk)
        pr.stdin.close()
        assert pr.wait() == 0, f'{p}: brotli exit {pr.returncode}'
    img = os.path.join(out, f'{p}.img')
    end, written = 0, 0
    with open(dat, 'rb') as d, open(img, 'wb') as o:
        for line in body:
            if not line.strip():
                continue
            cmd, arg = line.split(' ', 1)
            if cmd in ('zero', 'erase'):
                # fresh output file: these blocks are already zero.
                # "zero" counts toward the declared total, "erase" does not
                for a, b in ranges(arg):
                    end = max(end, b)
                    if cmd == 'zero':
                        written += b - a
                continue
            if cmd != 'new':
                sys.exit(f'{p}: command {cmd!r}: not a full OTA, refusing')
            for a, b in ranges(arg):
                o.seek(a * BS)
                n = (b - a) * BS
                buf = d.read(n)
                assert len(buf) == n, f'{p}: new.dat short at block {a}'
                o.write(buf)
                written += b - a
                end = max(end, b)
        assert d.read(1) == b'', f'{p}: new.dat has unread data'
        o.truncate(end * BS)
    os.remove(dat)
    print(f'{p}.img: {end} blocks ({end * BS} bytes), {written} written, '
          f'transfer.list v{ver} total {total}')
    assert written == total, f'{p}: wrote {written} != declared {total}'

def main():
    zp, out, brotli = sys.argv[1:4]
    os.makedirs(out, exist_ok=True)
    with zipfile.ZipFile(zp) as z:
        names = z.namelist()
        us = 'META-INF/com/google/android/updater-script'
        if us in names:
            open(os.path.join(out, 'updater-script'), 'wb').write(z.read(us))
        for p in ('system', 'vendor'):
            if f'{p}.transfer.list' not in names:
                sys.exit(f'{p}.transfer.list not in zip: {sorted(names)[:20]}')
            build(z, p, out, brotli)

if __name__ == '__main__':
    main()
