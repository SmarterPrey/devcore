// Fails when a note links to another note that the website will not have. Quartz shows such a link as
// plain text and says nothing. Run by build.sh; to run it alone: node site/check-links.mjs
import { readdirSync, readFileSync } from 'node:fs';
import path from 'node:path';

const garden = path.resolve(import.meta.dirname, process.argv[2] ?? '../garden');
const files = readdirSync(garden, { recursive: true })
  .map((f) => f.split(path.sep).join('/'))
  .filter((f) => !f.split('/').some((part) => part.startsWith('.')));
// Drawings are left out of the website.
const published = files.filter((f) => !f.startsWith('Excalidraw/'));
const notes = published.filter((f) => f.endsWith('.md'));
if (notes.length === 0) throw new Error(`No notes in ${garden}`);

// A link names a note by its file name or its path, in any case, with or without ".md".
const known = new Set(published.flatMap((f) => [f, f.replace(/\.md$/, ''), path.posix.basename(f), path.posix.basename(f, '.md')]).map((f) => f.toLowerCase()));

let links = 0;
const broken = [];
for (const note of notes) {
  let fence = null;
  readFileSync(path.join(garden, note), 'utf8').split('\n').forEach((line, i) => {
    const mark = /^\s*(?:>\s*)*(`{3,}|~{3,})/.exec(line)?.[1];
    if (mark && !fence) { fence = mark; return; }
    if (fence) { if (mark?.startsWith(fence)) fence = null; return; }
    for (const [, target] of line.replace(/`[^`]*`/g, '').matchAll(/\[\[([^\]]+)\]\]/g)) {
      const name = target.split(/\\?\||#/)[0].trim();
      if (!name) continue; // a link to a heading in the same note
      links++;
      if (!known.has(name.toLowerCase())) broken.push(`garden/${note}:${i + 1}: no note called "${name}" on the website`);
    }
  });
}
broken.forEach((b) => console.error(b));
console.log(`${links} links between ${notes.length} notes checked, ${broken.length} broken`);
process.exitCode = broken.length ? 1 : 0;
