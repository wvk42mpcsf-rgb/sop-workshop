# Check a reference ZIP without running its code

> **FOR TAB:** Local byte-integrity helper, 2026-11-08. This reads ZIP members as data. It never extracts files, imports upstream modules, runs their tests/build hooks, opens Roblox or contacts the network. A passing hash check is not a safety, licensing, compatibility or import-readiness verdict.

## Files

- [check_reference_bundle.py](check_reference_bundle.py): standard-library Python reader.
- [test_reference_bundle_checker.py](test_reference_bundle_checker.py): synthetic local tests for this reader, not game tests.

Read these short files first. No third-party Python packages, package manager or build step is needed. Keep both files in the same local folder if you choose to run the synthetic tests.

## Supported format

A local ZIP with one **root** `MANIFEST.csv`, containing unique `path`, `bytes` and `sha256` columns. Every non-directory member except the manifest itself must have a row. Nested original ZIPs are hashed as opaque bytes, not unpacked or executed. Extra CSV columns are ignored; duplicate columns/paths and malformed required values are rejected.

Demonstrated on the Signal/Trove, curve and grapple-metadata packets only. The original seven upstream archives and bow ZIP do not become supported just because they are in this library. Other manifest layouts, including nested manifests, need their own format check. This tool does not fetch anything from GitHub.

Example local commands, after saving the script and chosen ZIP:

```text
python3 check_reference_bundle.py 1-SIGNAL_TROVE_SOURCE.zip
python3 check_reference_bundle.py 2-CURVE_SOURCE.zip
python3 -m unittest -v test_reference_bundle_checker.py
```

The reader prints JSON and returns exit code 0 for byte agreement, 1 for a failed check, and the normal argument-parser error for invalid command syntax. Default limits: 5,000 members, 128 MiB declared uncompressed data, 2 MiB manifest. You can lower the first two with `--max-members` and `--max-mib`. Do not increase them casually for an unfamiliar archive.

## Demonstrated checks

Executed only the newly authored reader/tests and standard-library operations over inert data, not any upstream script, test or build tool.

- **36 synthetic tests passed.** They cover ordinary agreement, changed same-size/different-size payload, missing/extra files, duplicate archive entries/manifest rows/headers, invalid hashes/sizes, traversal/absolute/backslash/non-canonical paths, symbolic links, byte/member limits, nested/absent manifests, directory entries, empty-manifest behavior and opaque nested-ZIP handling. Eight added layout tests cover file/directory collisions and order independence, file-as-parent conflicts, nonempty directory entries and valid implicit/explicit parents.
- **Signal/Trove source packet:** 17 payload files, 438,098 payload bytes match its included manifest.
- **Curve source packet:** 8 payload files, 17,989 payload bytes match its included manifest.
- Both uploaded ZIPs were separately read back and hashed against the local originals before this guide was written. The checker does not authenticate a remote source itself.

An empty ZIP with a valid header-only manifest can report `PASS` with **0 payload files**. Look at the counts, not only the word PASS.

## November 9: byte agreement versus a coherent archive layout

Three inert counterexamples passed the earlier reader: a file named `folder` beside a directory named `folder/`; a file named `folder` beside `folder/a`; and a directory entry containing bytes that were not a manifest payload. These were synthetic local fixtures, not findings in the downloaded source packets. No files were extracted.

The reader now rejects those cases before reporting byte agreement. It checks all paths before evaluating parent relationships, so reordering entries cannot conceal a file used as a directory. Empty explicit directories and implicit parents remain supported. The check does not normalize, repair or extract a member.

**Regression evidence:** the eight new tests against the previous helper produced six expected failures and two valid-layout passes; the original 28 tests still passed. The revised helper passes all 36 tests. The original Signal/Trove (17 files, 438,098 bytes), curve (8 files, 17,989 bytes) and grapple-metadata (6 files, 12,733 bytes) packets were checked again with unchanged results. Only this original helper and its inert tests ran, never upstream code.

This is a narrower supported-layout contract, not proof of safe extraction. Case-folding, Unicode normalization, platform-reserved names and all operating-system path semantics are not exhaustively modeled. A PASS still means only the supported manifest and member bytes agree under these checks. Do not infer that the archive is portable to every filesystem or safe to execute.

## What it rejects and what remains untested

The reader rejects traversal/non-portable paths, symlink entries, encrypted entries, duplicate members, missing coverage and hash/size disagreement. It streams payload hashing within its configured budget. It does not repair or rewrite a file and never follows a member path onto the filesystem.

Encryption rejection, compressed-data corruption variants, unsupported compression methods, very large archives and cross-version Python/OS behavior were **not exhaustively tested**. Four small corruption fixtures are now covered in the follow-up below; that is not exhaustive malformed-archive coverage. The synthetic tests are not a parser security audit. ZIP metadata is still untrusted input; use reasonable size limits and an isolated local review workflow for unfamiliar files.

A malicious archive can include a self-consistent malicious manifest. Hashes cannot prove who authored the content, that code is safe, that licensing is complete or that SOP should adopt it. Keep original credits/licenses and the review scope. No command here approves game changes, imports, asset uploads or running third-party scripts.

## Additional demonstrated packet

The same checker also passed the grapple metadata companion: six payload files, 12,733 payload bytes. This adds a metadata-only example, not an upstream runtime test. No original source archive was modified. See [HOOK_SYSTEM_REVIEW.md](HOOK_SYSTEM_REVIEW.md).

## Optional maintenance: keep the library's local routes usable

[check_library_links.py](check_library_links.py) is an original, read-only navigation check for a local repository checkout. [test_library_links.py](test_library_links.py) contains its synthetic fixtures. Python 3.9 or newer is required; no third-party packages, network access, imports of resource code or game execution are used. Run from a local checkout root:

```text
python3 free_models_for_tab/check_library_links.py .
python3 -m unittest discover -s free_models_for_tab -p test_library_links.py -v
```

It checks the root README, top-level Markdown in both Tab libraries and the bow review. It reports missing local destinations, paths outside the checkout and unsupported/missing ATX heading anchors, with source line numbers. External destinations are counted but not fetched. Exit 0 means no error in that supported scope, not that every link on GitHub or the web works. Symlink path components and Markdown over 2 MiB are rejected. Both library folders must contain top-level Markdown; a missing/empty folder is an error, not a clean smaller scan. Nothing is changed or repaired.

**Recorded November 9 check:** 52 current Markdown pages, 297 local inline links and 18 heading links checked against live-read text and observed repository paths; no navigation errors found. This was a partial text snapshot with a separate path inventory, not a downloaded full checkout. All referenced Markdown needed for heading checks was present. 28 synthetic tests passed, including deliberately missing files/headings, encoded traversal, duplicate headings, fenced/inline code, parent paths, URL-encoded spaces, balanced parentheses, symlinks and missing source files. These are helper tests, not game or upstream tests.

**Parser boundary:** this is not a full CommonMark/GFM implementation. It handles simple inline links and ATX headings, including the forms used by this checked library. Reference-style links, raw HTML links/IDs, setext headings, multiline links, complex escaping/nested markup and GitHub-specific custom anchors are outside its coverage. A clean report does not validate those forms, remote URLs, rights, source freshness or gameplay. Confirm a changed route in GitHub too. This is optional upkeep, not another prerequisite for Tab's first item review.

## Optional local section search

[search_tab_library.py](search_tab_library.py) returns section headings, source line numbers and short excerpts from a local checkout of the two Tab libraries. [test_tab_library_search.py](test_tab_library_search.py) has its synthetic fixtures. Python 3.9+, standard library only. No network, resource-code imports, indexing service or file writes. This is an optional way to find one relevant section, not a new reading assignment.

```text
python3 free_models_for_tab/search_tab_library.py . distance lookup --limit 3
python3 free_models_for_tab/search_tab_library.py . callback cancellation
python3 -m unittest discover -s free_models_for_tab -p test_tab_library_search.py -v
```

All literal word tokens must occur within one section or its heading ancestry. Matching is case-insensitive, not semantic; `callback` and `callbacks` are different tokens. Heading matches rank above body-only matches; ties use file path and line order, not importance or recommendation quality. Results are JSON with a default limit of five (maximum 20). Excerpts are short, so open the section and its scope/source notes before relying on a finding. Line numbers can move after edits.

The fixed scope is top-level Markdown in `free_models_for_tab/` and `knowledge_for_tab/`, plus the bow review. The root README, historical game exports, upstream source trees, archives and other nested files are not searched. Both library directories must contain top-level Markdown, and the bow review must be present. Missing/empty folders and a missing bow review stop the command rather than silently shrink its coverage. Fenced code is omitted, while inline code, link text/URLs and tables remain searchable as text. ATX headings are recognized; complex Markdown/HTML is not rendered. Symlink sources, outside-root paths, invalid UTF-8 and files above 2 MiB report errors rather than silently claiming full coverage. Exit 1 means one or more source-read errors; no match with zero errors still exits 0.

**Recorded November 9 check:** 24 synthetic tests passed for section boundaries/ancestry, ranking, exact tokens, case/Unicode, code fences, scope, bow review, limits, missing libraries, unreadable text, symlinks and large files. On the current 51-page library-only text snapshot, `distance lookup` returned the specific curve lookup follow-up among its top results with zero read errors. This is a local text-search demonstration, not a game test, a complete repository search or proof that a missing result means a feature is absent. The snapshot is not a full downloaded checkout.


## November 9 helper correction: missing content is not a clean result

Synthetic incomplete-checkout fixtures exposed a false-clean result in the first navigation helper: a missing or empty library folder could disappear from discovery without an error. The first section search could silently omit a missing bow review, including a dangling symlink. Both helpers also accepted a directory symlink to another location inside the checkout even though their stated boundary rejected symlink sources.

The revised helpers reject symlink components, including parent directories, before reading Markdown. Discovery requires nonempty top-level Markdown in each library. The navigation check reports discovery errors as JSON with exit 1; search reports a discovery error through its argument parser with exit 2. Search still returns exit 1 for individual source-read errors after discovery and exit 0 for a valid no-match query. The bow review is required, not an optional source. These conservative checks do not prove every expected document is present: deleting just one file from a nonempty folder may still escape discovery, and an ordinary file renamed into the library is still ordinary text to these helpers.

**Regression evidence:** ten new inert fixtures against the exact earlier published helpers produced nine failures and one valid-checkout pass. With the correction, all **34 navigation tests and 28 search tests** pass, including the prior 52 cases. The current 51-page text snapshot still returns the curve lookup section for `distance lookup` without read errors. No archive contents, resource code, game or engine ran. No file is repaired or fetched automatically.

This is local helper correctness, not a current SOP item finding, a hostile-filesystem security audit or a full Markdown parser. The checkout is assumed to remain stable while a command runs; concurrent path replacement and OS-specific filesystem behavior are not modeled.


## November 9 ZIP-reader correction: original names and decoder failures

Two synthetic fixtures exposed an identity gap: Python's ZIP metadata can present a NUL-containing member name as a shortened `filename`, while preserving the original name separately. The earlier reader could therefore accept a manifest for that shortened path, including a shortened root manifest name. The reader now rejects a member when its original and parsed names differ, before using the parsed name as an identity. This is a demonstrated reader defect, not a finding in a collected source ZIP.

A separate small corrupted LZMA fixture reached the payload read but raised an uncaught decoder exception. The command now catches that optional decoder's error and returns its ordinary `FAIL` JSON with exit 1, rather than a traceback. Python builds without the optional decoder still start normally; an archive that needs an unavailable compression module fails through the existing error handler.

**Regression evidence:** six added tests against the exact earlier published reader produced three failures: two shortened-name fixtures were accepted, and the LZMA corruption fixture printed a traceback. The stored, deflate and BZIP2 corruption fixtures already failed cleanly. The revised reader passes all **42 synthetic tests**, including the previous 36. These fixtures are tiny inert bytes, never extracted or executed. Optional compression tests skip on a Python build that lacks their decoder; the recorded run skipped none. This does not test all damaged headers, all decoder versions, resource exhaustion or platform-specific filenames.
