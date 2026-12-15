// Merge the reviewers' .agent/review.json files into one Markdown comment for a PR.
// Usage: node render-review.mjs <dir> <reviewer>...   (reads <dir>/review-<reviewer>/review.json)
// Run it in a checkout of HEAD_SHA: it checks the findings' file names and line numbers there.
// Env: REPO, HEAD_SHA, RUN_URL, PATCH_ID. Comment goes to stdout.
// Appends "failed=<reviewers without a valid result>" to $GITHUB_OUTPUT.
//
// The input is written by an agent that read untrusted PR text, so it is validated and
// defused here: no @mentions, no links or images, no HTML (other workflows look for comment markers).
import { appendFileSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const SEVERITIES = ['blocker', 'major', 'minor'];
const MAX_FINDINGS = 8;
const MAX_TEXT = 1500;
const ZERO_WIDTH_SPACE = '\u200b';

const [dir, ...reviewers] = process.argv.slice(2);
const { REPO, HEAD_SHA, RUN_URL, PATCH_ID = '', GITHUB_OUTPUT } = process.env;
const server = process.env.GITHUB_SERVER_URL ?? 'https://github.com';

const clean = (text) =>
  String(text ?? '')
    .slice(0, MAX_TEXT)
    .replaceAll('@', `@${ZERO_WIDTH_SPACE}`)
    .replace(/<(?=[a-z/!?])/gi, `<${ZERO_WIDTH_SPACE}`)
    .replace(/\](?=[(:[])/g, `]${ZERO_WIDTH_SPACE}`)
    .trim();
const oneLine = (text) => clean(text).replace(/\s+/g, ' ');
const indent = (text) => clean(text).replace(/\r?\n/g, '\n  ');

function load(reviewer) {
  try {
    const review = JSON.parse(readFileSync(join(dir, `review-${reviewer}`, 'review.json'), 'utf8'));
    if (typeof review.summary !== 'string' || !Array.isArray(review.findings)) return null;
    if (!review.findings.every((f) => SEVERITIES.includes(f?.severity) && f.title)) return null;
    return review;
  } catch {
    return null;
  }
}

function lineCount(file) {
  try {
    return readFileSync(file, 'utf8').replace(/\n$/, '').split('\n').length;
  } catch {
    return null; // deleted by the PR, or never existed
  }
}

function location({ file, line }) {
  if (typeof file !== 'string' || !/^[\w.\-/]+$/.test(file) || file.split('/').includes('..')) return '';
  const lines = lineCount(file);
  if (lines === null) return ` \`${file}\``;
  // Reviewers sometimes give the line in the diff instead of the file.
  const hasLine = Number.isInteger(line) && line > 0 && line <= lines;
  const label = hasLine ? `${file}:${line}` : file;
  return ` [\`${label}\`](${server}/${REPO}/blob/${HEAD_SHA}/${file}${hasLine ? `#L${line}` : ''})`;
}

const results = reviewers.map((name) => ({ name, review: load(name) }));
const failed = results.filter((r) => !r.review).map((r) => r.name);
const findings = results
  .flatMap(({ name, review }) =>
    (review?.findings ?? []).slice(0, MAX_FINDINGS).map((finding) => ({ ...finding, name })),
  )
  .sort((a, b) => SEVERITIES.indexOf(a.severity) - SEVERITIES.indexOf(b.severity));

const counts = SEVERITIES.map((s) => [s, findings.filter((f) => f.severity === s).length])
  .filter(([, n]) => n > 0)
  .map(([s, n]) => `${n} ${s}`);

const out = ['<!-- agent-pr-review -->'];
// Only a complete review may be skipped next time, so a partial one leaves no patch id.
if (PATCH_ID && failed.length === 0) out.push(`<!-- patch-id:${PATCH_ID} -->`);
out.push('### Agent review', '');
if (findings.length > 0) out.push(`**Findings:** ${counts.join(', ')}`, '');
else if (failed.length === 0) out.push('**No findings.**', '');

for (const f of findings) {
  out.push(`- **${f.severity}** · ${f.name} · ${oneLine(f.title)}${location(f)}`);
  if (f.detail) out.push(`  ${indent(f.detail)}`);
  if (f.fix) out.push(`  **Fix:** ${indent(f.fix)}`);
}
if (findings.length > 0) out.push('');

out.push('| Reviewer | Result |', '|---|---|');
for (const { name, review } of results) {
  const result = review ? oneLine(review.summary).replaceAll('|', '\\|') : '**Did not finish; not reviewed.**';
  out.push(`| ${name} | ${result} |`);
}
out.push('', `Reviewed \`${String(HEAD_SHA).slice(0, 7)}\`. Advisory: the owner decides. [Run log](${RUN_URL})`);

console.log(out.join('\n'));
if (GITHUB_OUTPUT) appendFileSync(GITHUB_OUTPUT, `failed=${failed.join(' ')}\n`);
