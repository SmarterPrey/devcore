// Scans the container images that are deployed now, with Amazon ECR's basic scanning, and writes the
// findings as SARIF for GitHub code scanning. images.json names each image's stack and Dockerfile.
//
//   AWS_REGION=... node images.js <repository root> <output.sarif>
//
// It uses the AWS CLI and the caller's credentials. It changes nothing except to start a scan. Basic
// scanning is free, and ECR accepts one scan of an image a day.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { execFileSync } = require('node:child_process');

// The score GitHub turns into a severity label. Low and informational findings are left out.
const SCORE = { CRITICAL: '9.5', HIGH: '8.0', MEDIUM: '5.5' };

function aws(...args) {
  try {
    return { data: JSON.parse(execFileSync('aws', [...args, '--output', 'json'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 1 << 28 }) || '{}') };
  } catch (e) {
    return { error: String(e.stderr || e.message) };
  }
}

function must(result, what) {
  if (result.error) throw new Error(`${what}: ${result.error.trim()}`);
  return result.data;
}

// The image tags in a deployed stack's template, or undefined when the stack is not deployed.
function deployedTags(stack) {
  const result = aws('cloudformation', 'get-template', '--stack-name', stack);
  if (result.error?.includes('does not exist')) return undefined;
  const template = JSON.stringify(must(result, `Reading ${stack}`).TemplateBody);
  return [...new Set([...template.matchAll(/container-assets-[^"]*?:([0-9a-f]{64})/g)].map((m) => m[1]))];
}

function scanImage(repository, tag) {
  const image = ['--repository-name', repository, '--image-id', `imageTag=${tag}`];
  const started = aws('ecr', 'start-image-scan', ...image);
  // Already scanned in the last day: the findings from that scan are still there to read.
  if (started.error && !started.error.includes('LimitExceededException')) must(started, 'Starting a scan');
  for (let attempt = 0; attempt < 60; attempt++) {
    const result = aws('ecr', 'describe-image-scan-findings', ...image);
    const status = result.data?.imageScanStatus?.status;
    if (status === 'COMPLETE') return result.data.imageScanFindings?.findings ?? [];
    if (result.error && !result.error.includes('ScanNotFoundException')) must(result, 'Reading findings');
    if (status && !['IN_PROGRESS', 'PENDING'].includes(status)) throw new Error(`The scan ended as ${status}`);
    Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 5000);
  }
  throw new Error('The scan did not finish in five minutes');
}

// images: [{ stack, dockerfile, line, findings }]
function toSarif(images) {
  const rules = new Map();
  const merged = new Map();
  for (const { stack, dockerfile, line, findings } of images) {
    for (const f of findings) {
      const score = SCORE[f.severity];
      if (!score) continue;
      const attribute = (key) => f.attributes?.find((a) => a.key === key)?.value ?? 'unknown';
      const name = attribute('package_name');
      const rule = rules.get(f.name);
      if (!rule || Number(score) > Number(rule.properties['security-severity'])) {
        rules.set(f.name, {
          id: f.name,
          shortDescription: { text: `${f.name} in a container image` },
          fullDescription: { text: (f.description || f.name).slice(0, 1000) },
          ...(f.uri && { helpUri: f.uri }),
          help: { text: `Rebuild on a newer base image that has the fix. ${f.uri ?? ''}` },
          properties: { 'security-severity': score, tags: ['security', 'container'] },
        });
      }
      const key = [dockerfile, f.name, name].join('\n');
      const entry = merged.get(key) ?? { f, name, version: attribute('package_version'), dockerfile, line, stacks: new Set() };
      entry.stacks.add(stack);
      merged.set(key, entry);
    }
  }
  const results = [...merged].map(([key, { f, name, version, dockerfile, line, stacks }]) => ({
    ruleId: f.name,
    level: f.severity === 'MEDIUM' ? 'warning' : 'error',
    message: { text: `${f.name} (${f.severity.toLowerCase()}) in ${name} ${version}. Deployed in: ${[...stacks].sort().join(', ')}` },
    locations: [{ physicalLocation: { artifactLocation: { uri: dockerfile }, region: { startLine: line } } }],
    partialFingerprints: { primaryLocationLineHash: crypto.createHash('sha256').update(key).digest('hex') },
  }));
  return {
    $schema: 'https://json.schemastore.org/sarif-2.1.0.json',
    version: '2.1.0',
    runs: [{ tool: { driver: { name: 'Amazon ECR', informationUri: 'https://docs.aws.amazon.com/AmazonECR/latest/userguide/image-scanning-basic.html', rules: [...rules.values()] } }, results }],
  };
}

function main(root, output) {
  const listed = JSON.parse(fs.readFileSync(path.join(__dirname, 'images.json'), 'utf8'));
  const tracked = execFileSync('git', ['-C', root, 'ls-files', '*Dockerfile'], { encoding: 'utf8' }).split('\n').filter(Boolean);
  const missing = tracked.filter((d) => !listed.some((i) => i.dockerfile === d));
  if (missing.length) throw new Error(`Add these to images.json so that they are scanned: ${missing.join(', ')}`);

  const { Account: account } = must(aws('sts', 'get-caller-identity'), 'Signing in');
  const repository = `cdk-hnb659fds-container-assets-${account}-${process.env.AWS_REGION}`;
  const images = [];
  for (const { stack: base, dockerfile } of listed) {
    const lines = fs.readFileSync(path.join(root, dockerfile), 'utf8').split('\n');
    const line = lines.findLastIndex((l) => /^FROM /i.test(l)) + 1 || 1;
    const before = images.length;
    for (const stack of [`dev-${base}`, base]) {
      const tags = deployedTags(stack);
      if (!tags) { console.log(`${stack} is not deployed`); continue; }
      if (tags.length === 0) throw new Error(`${stack} is deployed, but no image was found in its template`);
      for (const tag of tags) images.push({ stack, dockerfile, line, findings: scanImage(repository, tag) });
      console.log(`Scanned ${stack}`);
    }
    if (images.length === before) throw new Error(`${base} is not deployed in any stage: nothing was scanned`);
  }
  fs.writeFileSync(output, JSON.stringify(toSarif(images), null, 2));
  console.log(`Scanned ${images.length} images. Findings are in code scanning.`);
}

module.exports = { toSarif };

if (require.main === module) {
  const [root, output] = process.argv.slice(2);
  if (!output) { console.error('Usage: node images.js <repository root> <output.sarif>'); process.exit(2); }
  main(root, output);
}
