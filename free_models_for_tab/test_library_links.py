"""FOR TAB: synthetic fixtures for the original offline navigation helper."""
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from check_library_links import audit, headings, inline_links


class NavigationTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / 'sub').mkdir()
        (self.root / 'README.md').write_text('# Root\n', encoding='utf-8')
        (self.root / 'sub/doc.md').write_text('# A heading\n## A heading\n', encoding='utf-8')

    def check(self, text):
        (self.root / 'README.md').write_text(text, encoding='utf-8')
        return audit(self.root, ['README.md'])

    def complete_checkout(self):
        for folder in ('free_models_for_tab', 'knowledge_for_tab'):
            (self.root / folder).mkdir()
            (self.root / folder / 'INDEX.md').write_text('# Index')
        bow = self.root / 'free_models_for_tab/bow-arrow-system'
        bow.mkdir()
        (bow / 'REVIEW.md').write_text('# Bow')

    def cli(self):
        run = subprocess.run([sys.executable, str(Path(__file__).with_name('check_library_links.py')),
                              str(self.root)], capture_output=True, text=True, timeout=5)
        return run.returncode, json.loads(run.stdout)

    def test_complete_checkout(self):
        self.complete_checkout()
        code, result = self.cli()
        self.assertEqual(code, 0)
        self.assertEqual(result['documents'], 4)

    def test_missing_library_is_not_clean(self):
        self.complete_checkout()
        (self.root / 'knowledge_for_tab/INDEX.md').unlink()
        (self.root / 'knowledge_for_tab').rmdir()
        code, result = self.cli()
        self.assertEqual(code, 1)
        self.assertFalse(result['ok'])

    def test_empty_library_is_not_clean(self):
        self.complete_checkout()
        (self.root / 'knowledge_for_tab/INDEX.md').unlink()
        self.assertEqual(self.cli()[0], 1)

    def test_symlink_library_is_not_clean(self):
        self.complete_checkout()
        (self.root / 'knowledge_for_tab/INDEX.md').unlink()
        (self.root / 'knowledge_for_tab').rmdir()
        (self.root / 'knowledge_for_tab').symlink_to(self.root / 'sub', target_is_directory=True)
        self.assertEqual(self.cli()[0], 1)

    def test_symlink_parent_source_rejected(self):
        (self.root / 'alias').symlink_to(self.root / 'sub', target_is_directory=True)
        self.assertFalse(audit(self.root, ['alias/doc.md'])['ok'])

    def test_symlink_parent_target_rejected(self):
        (self.root / 'alias').symlink_to(self.root / 'sub', target_is_directory=True)
        self.assertFalse(self.check('[go](alias/doc.md#a-heading)')['ok'])

    def test_existing_file(self):
        self.assertTrue(self.check('[go](sub/doc.md)')['ok'])

    def test_missing_file(self):
        self.assertFalse(self.check('[go](no.md)')['ok'])

    def test_valid_heading(self):
        self.assertTrue(self.check('[go](sub/doc.md#a-heading)')['ok'])

    def test_duplicate_heading(self):
        self.assertTrue(self.check('[go](sub/doc.md#a-heading-1)')['ok'])

    def test_bad_heading(self):
        self.assertFalse(self.check('[go](sub/doc.md#absent)')['ok'])

    def test_same_document(self):
        self.assertTrue(self.check('# Here\n[go](#here)')['ok'])

    def test_parent_link(self):
        (self.root / 'sub/doc.md').write_text('[up](../README.md)')
        self.assertTrue(audit(self.root, ['sub/doc.md'])['ok'])

    def test_escape(self):
        self.assertFalse(self.check('[go](../outside.md)')['ok'])

    def test_encoded_escape(self):
        self.assertFalse(self.check('[go](%2e%2e/outside.md)')['ok'])

    def test_external_is_not_verified(self):
        result = self.check('[web](https://example.invalid/x) [email](mailto:x@example.invalid)')
        self.assertEqual(result['external_links_skipped'], 2)
        self.assertEqual(result['local_links'], 0)

    def test_protocol_relative(self):
        self.assertEqual(self.check('[web](//example.invalid)')['external_links_skipped'], 1)

    def test_fenced_code_ignored(self):
        self.assertTrue(self.check('```text\n[no](missing.md)\n```')['ok'])

    def test_tilde_fence_ignored(self):
        self.assertTrue(self.check('~~~\n[no](missing.md)\n~~~')['ok'])

    def test_inline_code_ignored(self):
        self.assertTrue(self.check('`[no](missing.md)`')['ok'])

    def test_parentheses_in_filename(self):
        (self.root / 'a(b).md').write_text('# X')
        self.assertTrue(self.check('[go](a(b).md)')['ok'])

    def test_space_encoded_filename(self):
        (self.root / 'a b.md').write_text('# X')
        self.assertTrue(self.check('[go](a%20b.md)')['ok'])

    def test_angle_destination(self):
        (self.root / 'a b.md').write_text('# X')
        self.assertTrue(self.check('[go](<a b.md>)')['ok'])

    def test_title_after_destination(self):
        self.assertTrue(self.check('[go](sub/doc.md "title")')['ok'])

    def test_image(self):
        self.assertFalse(self.check('![alt](absent.png)')['ok'])

    def test_symlink(self):
        (self.root / 'alias.md').symlink_to(self.root / 'README.md')
        self.assertFalse(self.check('[go](alias.md)')['ok'])

    def test_missing_source(self):
        self.assertFalse(audit(self.root, ['absent.md'])['ok'])

    def test_invalid_utf8(self):
        (self.root / 'sub/doc.md').write_bytes(b'\xff')
        self.assertFalse(self.check('[go](sub/doc.md#a)')['ok'])

    def test_query_does_not_change_target(self):
        self.assertTrue(self.check('[go](sub/doc.md?plain=1#a-heading)')['ok'])

    def test_inventory_cannot_fake_heading_contents(self):
        result = audit(self.root, ['README.md'], {'README.md', 'sub/doc.md'})
        self.assertTrue(result['ok'])
        (self.root / 'README.md').write_text('[go](missing.md#x)')
        self.assertFalse(audit(self.root, ['README.md'], {'README.md', 'missing.md'})['ok'])

    def test_heading_punctuation(self):
        self.assertIn('hello-world--code', headings('# Hello, World! / `code`'))

    def test_heading_link_label(self):
        self.assertIn('see-here', headings('# See [here](page.md)'))

    def test_heading_suffix_collision(self):
        self.assertEqual(headings('# A\n# A\n# A-1\n# A'), {'a', 'a-1', 'a-1-1', 'a-2'})

    def test_line_numbers_preserved(self):
        self.assertEqual(list(inline_links('```\n[x](bad)\n```\n[x](good)')), [(4, 'good')])


if __name__ == '__main__':
    unittest.main()
