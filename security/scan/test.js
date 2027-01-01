// Proves the scanner reports a planted misconfiguration, points at its source, and does not report a
// rule that a resource meets. Also proves that it fails when there is nothing to scan.
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { scanInfrastructure: scan } = require('./infrastructure');
const { toSarif } = require('./images');

const root = fs.mkdtempSync(path.join(os.tmpdir(), 'scan-test-'));
const templates = path.join(root, 'templates');
fs.mkdirSync(path.join(root, 'part/lib'), { recursive: true });
fs.mkdirSync(path.join(templates, 'part'), { recursive: true });
fs.writeFileSync(path.join(root, 'part/lib/stack.ts'), "// stack\nnew s3.Bucket(this, 'Planted');\n");

fs.writeFileSync(path.join(templates, 'part/Stack.template.json'), JSON.stringify({
  Resources: {
    PlantedBucket: { Type: 'AWS::S3::Bucket', Metadata: { 'aws:cdk:path': 'Stack/Planted/Resource' } },
    Queue: {
      Type: 'AWS::SQS::Queue',
      Properties: { RedrivePolicy: { deadLetterTargetArn: 'example', maxReceiveCount: 3 } },
      Metadata: { 'aws:cdk:path': 'Stack/Queue/Resource' },
    },
  },
}));

const { results } = scan(root, templates).sarif.runs[0];
const planted = results.filter((r) => r.message.text.includes('Stack/Planted/Resource'));
assert(planted.some((r) => r.ruleId === 'AwsSolutions-S10'), 'a bucket that allows plain HTTP was not reported');
assert(planted.some((r) => r.ruleId === 'AwsSolutions-S1'), 'a bucket without access logs was not reported');
assert(!results.some((r) => r.ruleId === 'AwsSolutions-SQS3'), 'a queue with a dead-letter queue was reported as having none');
assert.deepEqual(planted[0].locations[0].physicalLocation, { artifactLocation: { uri: 'part/lib/stack.ts' }, region: { startLine: 2 } });
assert.equal(new Set(results.map((r) => r.partialFingerprints.primaryLocationLineHash)).size, results.length, 'two findings share a fingerprint');

// A template with no findings is a result, not a failure.
fs.writeFileSync(path.join(templates, 'part/Stack.template.json'), JSON.stringify({ Resources: { Topic: { Type: 'AWS::CloudFormation::WaitConditionHandle' } } }));
assert.equal(scan(root, templates).sarif.runs[0].results.length, 0);

fs.rmSync(path.join(templates, 'part/Stack.template.json'));
assert.throws(() => scan(root, templates), /nothing was scanned/);
fs.rmSync(root, { recursive: true });

const finding = (name, severity, pkg) => ({ name, severity, uri: 'https://example.com', attributes: [{ key: 'package_name', value: pkg }, { key: 'package_version', value: '1.0' }] });
const image = (stack, findings) => ({ stack, dockerfile: 'part/Dockerfile', line: 3, findings });
const run = toSarif([
  image('dev-Stack', [finding('CVE-1', 'HIGH', 'openssl'), finding('CVE-2', 'LOW', 'zlib')]),
  image('Stack', [finding('CVE-1', 'HIGH', 'openssl')]),
]).runs[0];
assert.equal(run.results.length, 1, 'the same finding in two stages must be one result, and low severity is left out');
assert.match(run.results[0].message.text, /openssl 1\.0.*Stack, dev-Stack/);
assert.equal(run.tool.driver.rules[0].properties['security-severity'], '8.0');

console.log('The scanner reports the planted misconfiguration, and combines image findings.');
