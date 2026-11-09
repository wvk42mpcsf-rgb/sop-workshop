"""FOR TAB: synthetic fixtures for the original offline section search."""
import tempfile
import unittest
from pathlib import Path
from search_tab_library import search, sections


class SearchTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        for name in ('free_models_for_tab', 'knowledge_for_tab'):
            (self.root / name).mkdir()
        (self.root / 'knowledge_for_tab/INDEX.md').write_text('# Index')
        bow = self.root / 'free_models_for_tab/bow-arrow-system'
        bow.mkdir()
        (bow / 'REVIEW.md').write_text('# Bow')
        self.file = self.root / 'free_models_for_tab/TEST.md'
        self.file.write_text('# Item\n## Recovery\nA callback survives cancellation.\n', encoding='utf-8')

    def run_search(self, query, limit=5):
        return search(self.root, query, limit)

    def test_missing_review_is_not_clean(self):
        (self.root / 'free_models_for_tab/bow-arrow-system/REVIEW.md').unlink()
        with self.assertRaises(ValueError):
            self.run_search('word')

    def test_broken_review_symlink_is_not_clean(self):
        review = self.root / 'free_models_for_tab/bow-arrow-system/REVIEW.md'
        review.unlink()
        review.symlink_to(self.root / 'absent.md')
        with self.assertRaises(ValueError):
            self.run_search('word')

    def test_review_parent_symlink_rejected(self):
        bow = self.root / 'free_models_for_tab/bow-arrow-system'
        (bow / 'REVIEW.md').unlink()
        bow.rmdir()
        alternate = self.root / 'other'
        alternate.mkdir()
        (alternate / 'REVIEW.md').write_text('# Outside\nuniqueword')
        bow.symlink_to(alternate, target_is_directory=True)
        with self.assertRaises(ValueError):
            self.run_search('uniqueword')

    def test_empty_library_is_not_clean(self):
        (self.root / 'knowledge_for_tab/INDEX.md').unlink()
        with self.assertRaises(ValueError):
            self.run_search('word')

    def test_casefold(self):
        self.assertEqual(self.run_search('CALLBACK')['matches_total'], 1)

    def test_all_terms(self):
        self.assertEqual(self.run_search('callback cancellation')['matches_total'], 1)

    def test_missing_term(self):
        self.assertEqual(self.run_search('callback unicorn')['matches_total'], 0)

    def test_not_substring(self):
        self.assertEqual(self.run_search('call')['matches_total'], 0)

    def test_heading_ancestry(self):
        r = self.run_search('item callback')['results'][0]
        self.assertEqual(r['headings'], ['Item', 'Recovery'])
        self.assertEqual(r['line'], 2)

    def test_heading_rank(self):
        self.file.write_text('# First\ncallback\n# Callback\nword\n')
        self.assertEqual(self.run_search('callback')['results'][0]['headings'], ['Callback'])

    def test_no_cross_section_match(self):
        self.file.write_text('# A\ncallback\n# B\ncancellation\n')
        self.assertEqual(self.run_search('callback cancellation')['matches_total'], 0)

    def test_code_omitted(self):
        self.file.write_text('# A\n```\nsecretword\n```\n')
        self.assertEqual(self.run_search('secretword')['matches_total'], 0)

    def test_tilde_code_omitted(self):
        self.file.write_text('# A\n~~~\nsecretword\n~~~\n')
        self.assertEqual(self.run_search('secretword')['matches_total'], 0)

    def test_unclosed_fence_omitted(self):
        self.file.write_text('# A\n```\nsecretword\n')
        self.assertEqual(self.run_search('secretword')['matches_total'], 0)

    def test_only_scoped_paths(self):
        (self.root / 'game.lua').write_text('secretword')
        self.assertEqual(self.run_search('secretword')['matches_total'], 0)

    def test_bow_review(self):
        d = self.root / 'free_models_for_tab/bow-arrow-system'
        (d / 'REVIEW.md').write_text('# Bow\nsecretword')
        self.assertEqual(self.run_search('secretword')['results'][0]['path'], 'free_models_for_tab/bow-arrow-system/REVIEW.md')

    def test_no_other_nested_sources(self):
        d = self.root / 'free_models_for_tab/raw'
        d.mkdir()
        (d / 'TEST.md').write_text('secretword')
        self.assertEqual(self.run_search('secretword')['matches_total'], 0)

    def test_limit(self):
        self.file.write_text('# A\nword\n# B\nword\n')
        r = self.run_search('word', 1)
        self.assertEqual((len(r['results']), r['matches_total']), (1, 2))

    def test_limit_rejected(self):
        with self.assertRaises(ValueError):
            self.run_search('word', 0)

    def test_blank_query(self):
        with self.assertRaises(ValueError):
            self.run_search('???')

    def test_missing_library(self):
        (self.root / 'knowledge_for_tab/INDEX.md').unlink()
        (self.root / 'knowledge_for_tab').rmdir()
        with self.assertRaises(ValueError):
            self.run_search('word')

    def test_invalid_utf8_is_error(self):
        self.file.write_bytes(b'\xff')
        self.assertEqual(len(self.run_search('word')['errors']), 1)

    def test_symlink_source_is_error(self):
        (self.root / 'knowledge_for_tab/ALIAS.md').symlink_to(self.file)
        self.assertEqual(len(self.run_search('word')['errors']), 1)

    def test_size_limit(self):
        self.file.write_text('x' * (2 * 1024 * 1024 + 1))
        self.assertEqual(len(self.run_search('word')['errors']), 1)

    def test_unicode(self):
        self.file.write_text('# Café\nDéjà vu', encoding='utf-8')
        self.assertEqual(self.run_search('café déjà')['matches_total'], 1)

    def test_excerpt_near_match(self):
        self.file.write_text('# A\n' + 'earlier ' * 100 + 'callback later')
        self.assertIn('callback', self.run_search('callback')['results'][0]['excerpt'])

    def test_preamble(self):
        self.file.write_text('callback\n# A\nother')
        self.assertEqual(self.run_search('callback')['results'][0]['line'], 1)

    def test_empty_section_still_searchable(self):
        self.file.write_text('# Callback\n## Details\n')
        self.assertEqual(self.run_search('callback')['matches_total'], 2)


if __name__ == '__main__':
    unittest.main()
