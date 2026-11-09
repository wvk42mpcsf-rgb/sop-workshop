#!/usr/bin/env python3
"""FOR TAB: synthetic standard-library tests for our local ZIP reader, not Roblox tests."""
import csv
import hashlib
import io
import json
import subprocess
import sys
from pathlib import Path
import tempfile
import unittest
import warnings
import zipfile
from check_reference_bundle import CheckError, verify


def manifest(rows):
    out = io.StringIO()
    writer = csv.writer(out)
    writer.writerow(['path', 'bytes', 'sha256'])
    writer.writerows(rows)
    return out.getvalue()


def record(name='payload.lua', data=b'inert source bytes'):
    return (name, len(data), hashlib.sha256(data).hexdigest())


class BundleCheckerTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.path = Path(self.tmp.name) / 'fixture.zip'

    def write(self, entries):
        with warnings.catch_warnings():
            warnings.simplefilter('ignore', UserWarning)
            with zipfile.ZipFile(self.path, 'w') as archive:
                for name, data in entries:
                    archive.writestr(name, data)

    def valid(self):
        return [('payload.lua', b'inert source bytes'), ('MANIFEST.csv', manifest([record()]))]

    def raw_name_fixture(self, original, replacement, manifest_rows):
        self.write([(original, b'x'), ('MANIFEST.csv', manifest(manifest_rows))])
        raw = self.path.read_bytes()
        self.assertEqual(len(original), len(replacement))
        self.assertEqual(raw.count(original.encode()), 2)
        self.path.write_bytes(raw.replace(original.encode(), replacement))

    def test_nul_original_payload_name_rejected(self):
        self.raw_name_fixture('payloadXhidden', b'payload\x00hidden', [record('payload', b'x')])
        with self.assertRaisesRegex(CheckError, 'original member name'):
            verify(self.path)

    def test_nul_original_manifest_name_rejected(self):
        self.write([('MANIFEST.csvXhidden', manifest([]))])
        raw = self.path.read_bytes()
        self.assertEqual(raw.count(b'MANIFEST.csvXhidden'), 2)
        self.path.write_bytes(raw.replace(b'MANIFEST.csvXhidden', b'MANIFEST.csv\x00hidden'))
        with self.assertRaisesRegex(CheckError, 'original member name'):
            verify(self.path)

    def corrupt_cli(self, compression):
        data = b'inert payload, never executed' * 30
        try:
            with zipfile.ZipFile(self.path, 'w', compression=compression) as archive:
                archive.writestr('payload', data)
                archive.writestr('MANIFEST.csv', manifest([record('payload', data)]))
        except RuntimeError as exc:
            self.skipTest(str(exc))
        with zipfile.ZipFile(self.path) as archive:
            info = archive.getinfo('payload')
            start = info.header_offset + 30 + len(info.filename.encode()) + len(info.extra)
            position = start + info.compress_size // 2
        raw = bytearray(self.path.read_bytes())
        raw[position] ^= 255
        self.path.write_bytes(raw)
        run = subprocess.run([sys.executable, str(Path(__file__).with_name('check_reference_bundle.py')),
                              str(self.path)], capture_output=True, text=True, timeout=5)
        self.assertEqual(run.returncode, 1)
        self.assertEqual(run.stderr, '')
        self.assertEqual(json.loads(run.stdout)['status'], 'FAIL')

    def test_stored_corruption_is_fail_json(self):
        self.corrupt_cli(zipfile.ZIP_STORED)

    def test_deflate_corruption_is_fail_json(self):
        self.corrupt_cli(zipfile.ZIP_DEFLATED)

    def test_bzip2_corruption_is_fail_json(self):
        self.corrupt_cli(zipfile.ZIP_BZIP2)

    def test_lzma_corruption_is_fail_json(self):
        self.corrupt_cli(zipfile.ZIP_LZMA)

    def test_valid(self):
        self.write(self.valid())
        self.assertEqual(verify(self.path)['payload_files'], 1)

    def test_changed_payload(self):
        self.write([('payload.lua', b'changed'), ('MANIFEST.csv', manifest([record()]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_same_size_changed_payload(self):
        self.write([('payload.lua', b'INERT SOURCE BYTES'), ('MANIFEST.csv', manifest([record()]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_extra(self):
        self.write(self.valid() + [('extra', b'x')])
        with self.assertRaises(CheckError): verify(self.path)

    def test_missing(self):
        self.write([('MANIFEST.csv', manifest([record()]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_duplicate_member(self):
        self.write(self.valid() + [('payload.lua', b'inert source bytes')])
        with self.assertRaises(CheckError): verify(self.path)

    def test_duplicate_manifest_row(self):
        self.write([('payload.lua', b'inert source bytes'), ('MANIFEST.csv', manifest([record(), record()]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_traversal(self):
        self.write([('../outside', b'x'), ('MANIFEST.csv', manifest([record('../outside', b'x')]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_absolute(self):
        self.write([('/outside', b'x'), ('MANIFEST.csv', manifest([record('/outside', b'x')]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_backslash(self):
        self.write([('a\\b', b'x'), ('MANIFEST.csv', manifest([record('a\\b', b'x')]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_symlink(self):
        link = zipfile.ZipInfo('payload.lua')
        link.create_system = 3
        link.external_attr = 0o120777 << 16
        self.write([(link, b'inert source bytes'), ('MANIFEST.csv', manifest([record()]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_byte_budget(self):
        self.write(self.valid())
        with self.assertRaises(CheckError): verify(self.path, max_total_bytes=1)

    def test_member_budget(self):
        self.write(self.valid())
        with self.assertRaises(CheckError): verify(self.path, max_members=1)

    def test_invalid_hash(self):
        self.write([('payload.lua', b'x'), ('MANIFEST.csv', manifest([('payload.lua', 1, 'no')]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_negative_size(self):
        self.write([('payload.lua', b'x'), ('MANIFEST.csv', manifest([('payload.lua', -1, '0' * 64)]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_nested_manifest_rejected(self):
        self.write([('nested/MANIFEST.csv', manifest([]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_manifest_self_entry(self):
        self.write([('MANIFEST.csv', manifest([record('MANIFEST.csv')]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_missing_columns(self):
        self.write([('MANIFEST.csv', 'path,size,hash\na,1,b\n')])
        with self.assertRaises(CheckError): verify(self.path)

    def test_directory_entry(self):
        data = b'x'
        self.write([('folder/', b''), ('folder/a', data), ('MANIFEST.csv', manifest([record('folder/a', data)]))])
        self.assertEqual(verify(self.path)['payload_files'], 1)

    def test_manifest_path_traversal(self):
        self.write([('payload.lua', b'x'), ('MANIFEST.csv', manifest([record('../outside', b'x')]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_duplicate_header(self):
        self.write([('MANIFEST.csv', 'path,bytes,sha256,path\na,1,b,a\n')])
        with self.assertRaises(CheckError): verify(self.path)

    def test_dot_member(self):
        self.write([('.', b'x'), ('MANIFEST.csv', manifest([record('.', b'x')]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_noncanonical_member(self):
        self.write([('folder//a', b'x'), ('MANIFEST.csv', manifest([record('folder//a', b'x')]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_zero_limits(self):
        self.write(self.valid())
        with self.assertRaises(CheckError): verify(self.path, max_members=0)

    def test_invalid_byte_count(self):
        self.write([('payload.lua', b'x'), ('MANIFEST.csv', manifest([('payload.lua', '1.0', '0' * 64)]))])
        with self.assertRaises(CheckError): verify(self.path)

    def test_empty_manifest_with_headers(self):
        self.write([('MANIFEST.csv', manifest([]))])
        self.assertEqual(verify(self.path)['payload_files'], 0)

    def test_nested_zip_is_only_hashed(self):
        # This payload is intentionally not a valid ZIP. The reader must not recurse into it.
        data = b'not a zip and never executed'
        self.write([('upstream.zip', data), ('MANIFEST.csv', manifest([record('upstream.zip', data)]))])
        self.assertEqual(verify(self.path)['payload_files'], 1)

    def test_file_directory_collision(self):
        self.write([('folder', b'x'), ('folder/', b''),
                    ('MANIFEST.csv', manifest([record('folder', b'x')]))])
        with self.assertRaisesRegex(CheckError, 'path collision'): verify(self.path)

    def test_directory_file_collision_reverse_order(self):
        self.write([('folder/', b''), ('folder', b'x'),
                    ('MANIFEST.csv', manifest([record('folder', b'x')]))])
        with self.assertRaisesRegex(CheckError, 'path collision'): verify(self.path)

    def test_file_used_as_parent(self):
        self.write([('folder', b'x'), ('folder/a', b'y'),
                    ('MANIFEST.csv', manifest([record('folder', b'x'), record('folder/a', b'y')]))])
        with self.assertRaisesRegex(CheckError, 'parent directory'): verify(self.path)

    def test_file_parent_appears_after_child(self):
        self.write([('folder/a', b'y'), ('folder', b'x'),
                    ('MANIFEST.csv', manifest([record('folder', b'x'), record('folder/a', b'y')]))])
        with self.assertRaisesRegex(CheckError, 'parent directory'): verify(self.path)

    def test_file_conflicts_with_deep_directory(self):
        self.write([('folder/a/b/', b''), ('folder', b'x'),
                    ('MANIFEST.csv', manifest([record('folder', b'x')]))])
        with self.assertRaisesRegex(CheckError, 'parent directory'): verify(self.path)

    def test_directory_data_not_silently_ignored(self):
        self.write([('folder/', b'opaque unlisted bytes'), ('MANIFEST.csv', manifest([]))])
        with self.assertRaisesRegex(CheckError, 'unmanifested data'): verify(self.path)

    def test_implicit_nested_directories_remain_valid(self):
        self.write([('folder/a/b', b'y'), ('MANIFEST.csv', manifest([record('folder/a/b', b'y')]))])
        self.assertEqual(verify(self.path)['payload_files'], 1)

    def test_explicit_parent_after_child_remains_valid(self):
        self.write([('folder/a', b'y'), ('folder/', b''),
                    ('MANIFEST.csv', manifest([record('folder/a', b'y')]))])
        self.assertEqual(verify(self.path)['payload_files'], 1)

    def test_empty_archive(self):
        self.write([])
        with self.assertRaises(CheckError): verify(self.path)


if __name__ == '__main__':
    unittest.main()
