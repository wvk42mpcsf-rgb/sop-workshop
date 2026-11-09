#!/usr/bin/env python3
"""FOR TAB: offline section search, limited to the two reference libraries.

Reads UTF-8 Markdown only. No network, imports of resource code, or file writes.
Literal token search, not semantic retrieval or proof that a feature is missing.
"""
import argparse
import json
import re
from pathlib import Path

MAX_BYTES = 2 * 1024 * 1024


def words(text):
    return re.findall(r'\w+', text.casefold(), re.UNICODE)


def sections(text):
    """Yield (line, heading ancestry, body), omitting fenced code blocks."""
    trail, body, start, fence = [], [], 1, None
    for number, line in enumerate(text.splitlines(), 1):
        marker = re.match(r'^ {0,3}(`{3,}|~{3,})', line)
        if fence:
            if re.match(r'^ {0,3}' + re.escape(fence[0]) + '{' + str(len(fence)) + r',}\s*$', line):
                fence = None
            continue
        if marker:
            fence = marker[1]
            continue
        heading = re.match(r'^ {0,3}(#{1,6})\s+(.+?)\s*#*$', line)
        if heading:
            if body or trail:
                yield start, [title for _, title in trail], '\n'.join(body)
            level, title = len(heading[1]), heading[2]
            while trail and trail[-1][0] >= level:
                trail.pop()
            trail.append((level, title))
            body, start = [], number
        else:
            body.append(line)
    if body or trail:
        yield start, [title for _, title in trail], '\n'.join(body)


def snippet(body, terms, width=240):
    text = re.sub(r'\s+', ' ', body).strip()
    # Center the excerpt near the first body match, not always the section start.
    match = next((m for m in re.finditer(r'\w+', text, re.UNICODE)
                  if m[0].casefold() in terms), None)
    start = max(0, match.start() - 70) if match else 0
    end = min(len(text), start + width)
    return ('...' if start else '') + text[start:end] + ('...' if end < len(text) else '')


def checked_source(path, root):
    current = root
    for part in path.relative_to(root).parts:
        current = current / part
        if current.is_symlink():
            raise ValueError('symlink source path component is not supported')
    if not path.resolve().is_relative_to(root):
        raise ValueError('outside-root source is not supported')


def library_paths(root):
    root = Path(root).resolve()
    paths = []
    for folder in ('free_models_for_tab', 'knowledge_for_tab'):
        directory = root / folder
        checked_source(directory, root)
        if not directory.is_dir():
            raise ValueError(f'expected real library directory: {folder}')
        markdown = list(directory.glob('*.md'))
        if not markdown:
            raise ValueError(f'no top-level library Markdown: {folder}')
        paths.extend(markdown)
    bow = root / 'free_models_for_tab/bow-arrow-system/REVIEW.md'
    checked_source(bow, root)
    if not bow.is_file():
        raise ValueError('expected bow-arrow-system/REVIEW.md')
    paths.append(bow)
    return sorted(set(paths))


def search(root, query, limit=5):
    root = Path(root).resolve()
    terms = set(words(query))
    if not terms:
        raise ValueError('query needs at least one letter, digit or underscore token')
    if not 1 <= limit <= 20:
        raise ValueError('limit must be from 1 through 20')
    matches, errors, scanned = [], [], 0
    for path in library_paths(root):
        relative = str(path.relative_to(root))
        try:
            checked_source(path, root)
            if not path.is_file():
                raise ValueError('expected a regular Markdown file')
            if path.stat().st_size > MAX_BYTES:
                raise ValueError('Markdown exceeds 2 MiB limit')
            text = path.read_text(encoding='utf-8')
            scanned += 1
        except (OSError, ValueError, UnicodeError) as exc:
            errors.append({'path': relative, 'error': str(exc)})
            continue
        for line, ancestry, body in sections(text):
            heading_terms = set(words(' '.join(ancestry)))
            body_terms = set(words(body))
            if not terms <= heading_terms | body_terms:
                continue
            score = 3 * len(terms & heading_terms) + len(terms & body_terms)
            matches.append({'path': relative, 'line': line, 'headings': ancestry,
                            'score': score, 'excerpt': snippet(body, terms)})
    matches.sort(key=lambda r: (-r['score'], r['path'], r['line']))
    return {'query_tokens': sorted(terms), 'documents_scanned': scanned,
            'matches_total': len(matches), 'results': matches[:limit], 'errors': errors,
            'scope': 'library top-level Markdown and bow review; fenced code omitted'}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path, help='local repository checkout root')
    parser.add_argument('query', nargs='+', help='all literal word tokens must match one section')
    parser.add_argument('--limit', type=int, default=5)
    args = parser.parse_args()
    try:
        result = search(args.root, ' '.join(args.query), args.limit)
    except (OSError, ValueError) as exc:
        parser.error(str(exc))
    print(json.dumps(result, indent=2, ensure_ascii=False))
    return 1 if result['errors'] else 0


if __name__ == '__main__':
    raise SystemExit(main())
