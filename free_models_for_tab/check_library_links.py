#!/usr/bin/env python3
"""FOR TAB: offline, read-only check of simple library Markdown navigation.

No network, dependency imports, game files, subprocesses, or file writes.
Supported: inline Markdown links, ATX headings, duplicate heading suffixes.
Not a complete Markdown parser or a GitHub renderer. See CHECKING_FILES.md.
"""
import argparse
import html
import json
import re
import unicodedata
from pathlib import Path
from urllib.parse import unquote, urlsplit

MAX_BYTES = 2 * 1024 * 1024


def prose(text):
    """Blank fenced blocks while preserving line numbers."""
    output, fence = [], None
    for line in text.splitlines():
        marker = re.match(r'^ {0,3}(`{3,}|~{3,})', line)
        if marker and fence is None:
            fence = marker[1]
            output.append('')
        elif fence is not None:
            if re.match(r'^ {0,3}' + re.escape(fence[0]) + '{' + str(len(fence)) + r',}\s*$', line):
                fence = None
            output.append('')
        else:
            output.append(line)
    return '\n'.join(output)


def headings(text):
    counts, result = {}, set()
    for line in prose(text).splitlines():
        match = re.match(r'^ {0,3}#{1,6}\s+(.+?)\s*#*$', line)
        if not match:
            continue
        title = re.sub(r'!?\[([^\]]*)\]\([^)]*\)', r'\1', match[1])
        title = html.unescape(re.sub(r'<[^>]+>', '', title)).lower()
        slug = ''.join(c for c in title if c in ' -_' or unicodedata.category(c)[0] in 'LN').replace(' ', '-')
        suffix = counts.get(slug, 0)
        counts[slug] = suffix + 1
        candidate = slug if suffix == 0 else f'{slug}-{suffix}'
        while candidate in result:
            suffix += 1
            counts[slug] = suffix + 1
            candidate = f'{slug}-{suffix}'
        result.add(candidate)
    return result


def inline_links(text):
    """Yield line, destination for simple inline links; balance URL parentheses."""
    for number, line in enumerate(prose(text).splitlines(), 1):
        line = re.sub(r'(`+).*?\1', '', line)
        for match in re.finditer(r'(?<!\\)\]\(', line):
            start = match.end()
            if start < len(line) and line[start] == '<':
                end = line.find('>', start + 1)
                if end >= 0:
                    yield number, line[start + 1:end]
                continue
            depth, end = 0, start
            while end < len(line):
                char = line[end]
                if char == '\\':
                    end += 2
                    continue
                if char == '(':
                    depth += 1
                elif char == ')':
                    if depth == 0:
                        break
                    depth -= 1
                elif char.isspace() and depth == 0:
                    break
                end += 1
            if end > start:
                yield number, line[start:end]


def safe_text(path, root):
    resolved = path.resolve()
    if not resolved.is_relative_to(root) or path.is_symlink():
        raise ValueError('path escapes root or is a symlink')
    if path.stat().st_size > MAX_BYTES:
        raise ValueError('Markdown exceeds 2 MiB limit')
    return path.read_text(encoding='utf-8')


def audit(root, sources, inventory=None):
    """inventory is optional path-only evidence for a partial text snapshot.

    CLI uses the actual checkout. An inventory cannot validate missing target
    Markdown contents, so unresolved heading checks are reported as errors.
    """
    root = Path(root).resolve()
    result = {'documents': 0, 'local_links': 0, 'external_links_skipped': 0,
              'heading_links': 0, 'errors': []}
    cache = {}
    for source in sources:
        path = root / source
        try:
            text = safe_text(path, root)
        except (OSError, ValueError, UnicodeError) as exc:
            result['errors'].append({'source': str(source), 'error': str(exc)})
            continue
        result['documents'] += 1
        for line, destination in inline_links(text):
            try:
                url = urlsplit(destination)
                if url.scheme or url.netloc:
                    result['external_links_skipped'] += 1
                    continue
                result['local_links'] += 1
                target = path.parent / unquote(url.path) if url.path else path
                resolved = target.resolve()
                if not resolved.is_relative_to(root):
                    raise ValueError('target escapes repository root')
                relative = str(resolved.relative_to(root))
                if target.is_symlink():
                    raise ValueError('symlink target is outside this checker contract')
                exists = target.exists() if inventory is None else relative in inventory
                if not exists:
                    raise ValueError('missing local target')
                if url.fragment and target.suffix.lower() == '.md':
                    result['heading_links'] += 1
                    if relative not in cache:
                        cache[relative] = headings(safe_text(target, root))
                    if unquote(url.fragment) not in cache[relative]:
                        raise ValueError('missing supported ATX heading anchor')
            except (OSError, ValueError, UnicodeError) as exc:
                result['errors'].append({'source': str(source), 'line': line,
                                         'link': destination, 'error': str(exc)})
    result['ok'] = not result['errors']
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path, help='repository checkout root')
    args = parser.parse_args()
    root = args.root.resolve()
    sources = [Path('README.md')]
    sources += [p.relative_to(root) for p in sorted((root / 'free_models_for_tab').glob('*.md'))]
    sources += [Path('free_models_for_tab/bow-arrow-system/REVIEW.md')]
    sources += [p.relative_to(root) for p in sorted((root / 'knowledge_for_tab').glob('*.md'))]
    result = audit(root, sources)
    print(json.dumps(result, indent=2))
    return 0 if result['ok'] else 1


if __name__ == '__main__':
    raise SystemExit(main())
