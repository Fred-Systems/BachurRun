import json
import os
import struct
import sys
import zipfile
import hashlib


def u16(b, p):
    return struct.unpack_from("<H", b, p)[0]


def u32(b, p):
    return struct.unpack_from("<I", b, p)[0]


def u64(b, p):
    return struct.unpack_from("<Q", b, p)[0]


def string_pool(b, off):
    strings = []
    count = u32(b, off + 8)
    flags = u32(b, off + 16)
    start = u32(b, off + 20)
    base = off + start
    for i in range(min(count, 5000)):
        p = base + u32(b, off + 28 + i * 4)
        if flags & 0x100:
            n = b[p]
            p += 1
            if n & 0x80:
                n = ((n & 0x7F) << 8) | b[p]
                p += 1
            p += 1
            strings.append(b[p:p + n].decode("utf-8", "replace"))
        else:
            n = u16(b, p)
            p += 2
            strings.append(b[p:p + n * 2].decode("utf-16le", "replace"))
    return strings


def manifest_info(b):
    strings = []
    resource_ids = []
    off = 8
    while off + 8 <= len(b):
        ctype = u16(b, off)
        hsize = u16(b, off + 2)
        csize = u32(b, off + 4)
        if csize < 8 or off + csize > len(b):
            break
        if ctype == 0x0001:
            strings = string_pool(b, off)
        elif ctype == 0x0180:
            n = (csize - hsize) // 4
            resource_ids = [u32(b, off + hsize + i * 4) for i in range(n)]
        elif ctype == 0x0102:
            name_idx = u32(b, off + 20)
            name = strings[name_idx] if name_idx < len(strings) else ""
            if name != "manifest":
                off += csize
                continue
            attr_start = off + 16 + u16(b, off + 24)
            attr_count = u16(b, off + 28)
            result = {}
            for i in range(attr_count):
                p = attr_start + i * 20
                ns = u32(b, p)
                ni = u32(b, p + 4)
                raw = u32(b, p + 8)
                dtype = b[p + 15]
                data = u32(b, p + 16)
                aname = strings[ni] if ni < len(strings) else ""
                aid = resource_ids[ni] if ni < len(resource_ids) else 0
                if aname == "package" and ns in (0, 4294967295):
                    result["package"] = strings[raw] if raw < len(strings) else ""
                if aid == 0x0101021B:
                    result["version_code"] = data
                if aid == 0x0101021C:
                    result["version_name"] = strings[raw] if raw < len(strings) else ""
            return result
        off += csize
    return {}


def cert_from_signing_block(data):
    end = data.rfind(b"PK\x05\x06")
    if end < 0:
        return b""
    cd = u32(data, end + 16)
    if cd < 32:
        return b""
    footer = cd - 24
    size = u64(data, footer)
    if size <= 0 or size > cd - 8:
        return b""
    pos = cd - size
    while pos + 12 <= footer:
        plen = u64(data, pos)
        if plen < 4 or pos + plen > footer:
            break
        pid = u32(data, pos + 8)
        if pid in (0x7109871A, 0xF05368C0, 0x1B93AD61):
            p = pos + 12
            limit = pos + plen
            signers_len = u32(data, p)
            p += 4
            signers_end = min(p + signers_len, limit)
            while p + 4 <= signers_end:
                slen = u32(data, p)
                p += 4
                signer_end = min(p + slen, signers_end)
                signed_len = u32(data, p)
                p += 4
                signed_end = min(p + signed_len, signer_end)
                q = p
                if q + 4 > signed_end:
                    break
                q += 4 + u32(data, q)
                if q + 4 > signed_end:
                    break
                certs_len = u32(data, q)
                q += 4
                certs_end = min(q + certs_len, signed_end)
                while q + 4 <= certs_end:
                    clen = u32(data, q)
                    q += 4
                    if 64 <= clen <= 8192 and q + clen <= certs_end:
                        return data[q:q + clen]
                    q += clen
                p = signer_end
        pos += plen
    return b""


def alignment_report(path):
    bad = []
    with open(path, "rb") as f:
        data = f.read()
    pos = 0
    while pos + 30 <= len(data) and data[pos:pos + 4] == b"PK\x03\x04":
        method = u16(data, pos + 8)
        nlen = u16(data, pos + 26)
        elen = u16(data, pos + 28)
        csize = u32(data, pos + 18)
        start = pos + 30 + nlen + elen
        name = data[pos + 30:pos + 30 + nlen].decode("utf-8", "replace")
        if method == 0 and name.startswith("lib/") and name.endswith(".so") and start % 4:
            bad.append((name, start % 4))
        end = start + csize
        if data[start:start + 4] == b"PK\x07\x08":
            end += u32(data, start + 20)
        pos = end
    return bad


def main():
    path = sys.argv[1]
    expected_package = os.environ.get("PACKAGE_ID", "com.fredsystems.bachurrun")
    expected_name = os.environ.get("VERSION_NAME", "1.0.0")
    expected_code = int(os.environ.get("VERSION_CODE", "10000"))
    expected_fp = os.environ.get("CERT_FINGERPRINT", "").replace(":", "").upper()
    checks = {}
    with zipfile.ZipFile(path) as z:
        manifest = z.read("AndroidManifest.xml")
    info = manifest_info(manifest)
    checks["package"] = info.get("package") == expected_package
    checks["version_name"] = info.get("version_name") == expected_name
    checks["version_code"] = info.get("version_code") == expected_code
    data = open(path, "rb").read()
    cert = cert_from_signing_block(data)
    fp = hashlib.sha256(cert).hexdigest().upper() if cert else ""
    checks["signing_certificate"] = bool(expected_fp) and fp == expected_fp
    checks["zip_aligned"] = len(alignment_report(path)) == 0
    checks["zip_integrity"] = zipfile.ZipFile(path).testzip() is None
    checks["has_game_data"] = any(n.startswith("assets/") for n in zipfile.ZipFile(path).namelist())
    report = {
        "apk": path,
        "sha256": hashlib.sha256(data).hexdigest(),
        "size_bytes": len(data),
        "package": info.get("package"),
        "version_name": info.get("version_name"),
        "version_code": info.get("version_code"),
        "certificate_sha256": fp,
        "checks": checks,
        "all_passed": all(checks.values()),
    }
    print(json.dumps(report, indent=2))
    with open(os.path.splitext(path)[0] + "-verification.json", "w") as f:
        json.dump(report, f, indent=2)
    sys.exit(0 if report["all_passed"] else 1)


if __name__ == "__main__":
    main()
