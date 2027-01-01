#!/usr/bin/env bash
# Checks the repository's Markdown (spec 0003, R7). Run it before a commit that changes a document.
# It fails on: a root README or AGENTS.md over its limits, an empty heading, a placeholder phrase,
# a relative link to a missing file, an `npm run` name in the root README that no part has, or a
# Copilot file that differs from AGENTS.md.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
python3 - <<'PY'
import json, os, re, subprocess, sys
from urllib.parse import unquote

def git(*pathspecs):
    out = subprocess.run(['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard', *pathspecs],
                         capture_output=True, text=True, check=True).stdout
    return [f for f in out.split('\0') if f and os.path.exists(f) and '/.obsidian/' not in f]

problems = []
def problem(path, line, text):
    problems.append(f'{path}:{line}: {text}')

def outside_code(text):
    """(line number, line) for each line that is not front matter or in a fenced code block."""
    fence, lines = None, text.split('\n')
    start = lines.index('---', 1) + 1 if lines[0] == '---' and '---' in lines[1:] else 0
    for n, line in enumerate(lines[start:], start + 1):
        mark = re.match(r'\s*(`{3,}|~{3,})', line)
        if mark and fence is None:
            fence = mark.group(1)
            yield n, '<code>'
        elif mark and mark.group(1).startswith(fence):
            fence = None
        elif fence is None:
            yield n, line

LIMITS = {'README.md': (150, 7), 'AGENTS.md': (80, None)}
PLACEHOLDER = re.compile(r'\b(TODO|TBD|FIXME|lorem ipsum)\b|^\W*(coming soon|to do|not applicable|n/a)\W*$', re.I)

docs = git('*.md')
for path in docs:
    text = open(path, encoding='utf-8').read()
    lines = list(outside_code(text))
    heads = [(n, len(m.group(1)), m.group(2)) for n, l in lines if (m := re.match(r'(#{1,6})\s+(.+)', l))]
    if path in LIMITS:
        most, sections = LIMITS[path]
        count = len(text.rstrip('\n').split('\n'))
        if count > most: problem(path, count, f'{count} lines; the limit is {most}')
        if sections:
            if sum(level == 2 for _, level, _ in heads) > sections: problem(path, 1, f'more than {sections} sections')
            for n, level, _ in heads:
                if level > 2: problem(path, n, 'heading deeper than the second level')
    # A drawing's Markdown file is data that Excalidraw writes.
    if path.endswith('.excalidraw.md'): continue
    open_head = None
    for n, line in lines + [(len(text.split('\n')), None)]:
        m = re.match(r'(#{1,6})\s+(.+)', line) if line else None
        if line is None or m:
            if open_head and (line is None or len(m.group(1)) <= open_head[1]):
                problem(path, open_head[0], f'nothing under the heading "{open_head[2]}"')
            open_head = (n, len(m.group(1)), m.group(2)) if m else None
        elif line.strip():
            open_head = None
        if not line: continue
        plain = re.sub(r'`[^`]*`|"[^"]*"', '', line)
        if PLACEHOLDER.search(plain): problem(path, n, 'placeholder phrase')
        for target in re.findall(r'\]\(<?([^)>]+?)>?\)', re.sub(r'`[^`]*`', '', line)):
            if re.match(r'[a-z][a-z0-9+.-]*:|#|/', target, re.I): continue
            where = os.path.join(os.path.dirname(path), unquote(target.split('#')[0]))
            if not os.path.exists(where): problem(path, n, f'link to a missing file: {target}')

scripts = {name for p in git('*package.json') for name in json.load(open(p)).get('scripts', {})}
for n, line in enumerate(open('README.md', encoding='utf-8'), 1):
    for name in re.findall(r'npm run ([\w:-]+)', line):
        if name not in scripts: problem('README.md', n, f'no part has the script "{name}"')

want = subprocess.run(['.github/scripts/sync-agent-instructions.sh', '--print'], capture_output=True, text=True, check=True).stdout
copy = '.github/copilot-instructions.md'
if not os.path.exists(copy) or open(copy, encoding='utf-8').read() != want:
    problem(copy, 1, 'differs from AGENTS.md; run .github/scripts/sync-agent-instructions.sh')

if not docs: problem('.', 1, 'found no Markdown to check')
for p in problems: print(p)
print(f'{len(docs)} documents checked, {len(problems)} problems')
sys.exit(bool(problems))
PY
