#!/usr/bin/env python3
"""FOR TAB: verify local reference ZIP manifests without extraction or execution.

Read-only, standard library only. Hash agreement is not a safety or rights verdict.
Supports the root MANIFEST.csv format in SIGNAL_TROVE_SOURCE and CURVE_SOURCE.
"""
import argparse
import csv
import hashlib
import io
import json
from pathlib import PurePosixPath
import re
import stat
import sys
import zipfile
import zlib

try:
    import lzma
except ImportError:  # Some Python builds omit this optional decoder.
    LZMA_ERRORS = ()
else:
    LZMA_ERRORS = (lzma.LZMAError,)


class CheckError(Exception):
    pass


def checked_path(name):
    if not name or name == '.' or '\\' in name or ':' in name:
        raise CheckError('empty or non-portable member path')
    if any(ord(c) < 32 or ord(c) == 127 for c in name):
        raise CheckError('control character in member path')
    p = PurePosixPath(name)
    if p.is_absolute() or '..' in p.parts or str(p) != name:
        raise CheckError('non-canonical or traversing member path')
    return name


def verify(archive_path, max_total_bytes=128 * 1024 * 1024, max_members=5000):
    if max_total_bytes <= 0 or max_members <= 0:
        raise CheckError('limits must be positive')
    with zipfile.ZipFile(archive_path) as archive:
        members = archive.infolist()
        if len(members) > max_members:
            raise CheckError('archive exceeds member limit')
        names = set()
        path_kinds = {}
        payload = {}
        declared_total = 0
        for member in members:
            # ZipInfo.filename can be truncated at NUL (or normalized by the
            # host library). Reject that alias before using it as an identity.
            if member.orig_filename != member.filename:
                raise CheckError('original member name differs from parsed path')
            name = member.filename[:-1] if member.is_dir() else member.filename
            checked_path(name)
            if member.filename in names:
                raise CheckError('duplicate ZIP member: ' + member.filename)
            names.add(member.filename)
            if name in path_kinds:
                raise CheckError('file/directory path collision: ' + name)
            path_kinds[name] = member.is_dir()
            if member.is_dir() and member.file_size != 0:
                raise CheckError('directory entry contains unmanifested data: ' + member.filename)
            if stat.S_ISLNK(member.external_attr >> 16):
                raise CheckError('symbolic links are not supported: ' + member.filename)
            if member.flag_bits & 1:
                raise CheckError('encrypted members are not supported')
            declared_total += member.file_size
            if declared_total > max_total_bytes:
                raise CheckError('archive exceeds uncompressed byte limit')
            if not member.is_dir():
                payload[member.filename] = member
        # Check after gathering every entry so archive order cannot hide a conflict.
        for name in path_kinds:
            for parent in PurePosixPath(name).parents:
                parent_name = str(parent)
                if parent_name != '.' and path_kinds.get(parent_name) is False:
                    raise CheckError('file used as parent directory: ' + parent_name)
        if 'MANIFEST.csv' not in payload:
            raise CheckError('expected one root MANIFEST.csv; nested formats are not supported')
        manifest_info = payload.pop('MANIFEST.csv')
        if manifest_info.file_size > 2 * 1024 * 1024:
            raise CheckError('manifest exceeds 2 MiB limit')
        reader = csv.DictReader(io.StringIO(archive.read(manifest_info).decode('utf-8-sig')))
        fields = reader.fieldnames or []
        if len(fields) != len(set(fields)) or not {'path', 'bytes', 'sha256'} <= set(fields):
            raise CheckError('manifest must have unique path, bytes and sha256 columns')
        expected = {}
        for row in reader:
            if len(expected) >= max_members:
                raise CheckError('manifest exceeds row limit')
            if None in row or any(row.get(k) is None for k in ('path', 'bytes', 'sha256')):
                raise CheckError('malformed manifest row')
            name = checked_path(row['path'])
            if name == 'MANIFEST.csv' or name in expected:
                raise CheckError('self-entry or duplicate manifest path: ' + name)
            if not re.fullmatch(r'[0-9]+', row['bytes']):
                raise CheckError('invalid byte count for ' + name)
            digest = row['sha256'].lower()
            if not re.fullmatch(r'[0-9a-f]{64}', digest):
                raise CheckError('invalid SHA-256 for ' + name)
            expected[name] = (int(row['bytes']), digest)
        missing = sorted(set(expected) - set(payload))
        extra = sorted(set(payload) - set(expected))
        if missing or extra:
            raise CheckError('manifest coverage mismatch: ' + json.dumps({'missing': missing, 'extra': extra}))
        checked_bytes = 0
        for name in sorted(expected):
            size, expected_digest = expected[name]
            member = payload[name]
            if member.file_size != size:
                raise CheckError('size mismatch: ' + name)
            digest = hashlib.sha256()
            actual_size = 0
            with archive.open(member) as stream:
                while True:
                    block = stream.read(1024 * 1024)
                    if not block:
                        break
                    actual_size += len(block)
                    if actual_size > size or checked_bytes + actual_size > max_total_bytes:
                        raise CheckError('stream exceeds size/byte budget: ' + name)
                    digest.update(block)
            if actual_size != size or digest.hexdigest() != expected_digest:
                raise CheckError('hash or streamed-size mismatch: ' + name)
            checked_bytes += actual_size
        return {'status': 'PASS', 'payload_files': len(expected), 'payload_bytes': checked_bytes,
                'scope': 'Byte identity against the included manifest only; no extraction, execution, safety or rights verdict.'}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive', help='local reference ZIP')
    parser.add_argument('--max-mib', type=int, default=128, help='uncompressed byte budget in MiB (default 128)')
    parser.add_argument('--max-members', type=int, default=5000)
    args = parser.parse_args(argv)
    try:
        result = verify(args.archive, args.max_mib * 1024 * 1024, args.max_members)
    except (CheckError, OSError, zipfile.BadZipFile, RuntimeError, UnicodeError, csv.Error, ValueError, NotImplementedError, zlib.error) + LZMA_ERRORS as error:
        print(json.dumps({'status': 'FAIL', 'reason': str(error)}))
        return 1
    print(json.dumps(result))
    return 0


if __name__ == '__main__':
    sys.exit(main())
