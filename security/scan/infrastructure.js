// Checks finished CloudFormation templates with cdk-nag and returns the findings as SARIF, the format
// GitHub code scanning reads. It works on templates, so no app needs to add cdk-nag itself.
//
//   node infrastructure.js <repository root> <templates directory> <output.sarif>
//
// The templates directory mirrors the repository: <templates>/<path of the app>/<stack>.template.json,
// where the app's path is the directory that holds its cdk.json.
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const crypto = require('node:crypto');
const { App, Stack, Validations, DefaultStackSynthesizer } = require('aws-cdk-lib');
const { CfnInclude } = require('aws-cdk-lib/cloudformation-include');
const { AwsSolutionsChecks } = require('cdk-nag');

const DOCS = 'https://github.com/cdklabs/cdk-nag/blob/main/RULES.md';

// Returns [{ rule, detail, description, logicalId }] for one template.
function check(templateFile) {
  const outdir = fs.mkdtempSync(path.join(os.tmpdir(), 'scan-'));
  const app = new App({ outdir });
  const stack = new Stack(app, 'Scan', { synthesizer: new DefaultStackSynthesizer({ generateBootstrapVersionRule: false }) });
  new CfnInclude(stack, 'Template', { templateFile });
  // A clean template leaves cdk-nag out of the report, which would look the same as cdk-nag never
  // running. Watch the call to tell them apart.
  const nag = new AwsSolutionsChecks(app);
  const validate = nag.validate.bind(nag);
  let ran = false;
  nag.validate = (...args) => { ran = true; return validate(...args); };
  Validations.of(app).addPlugins(nag);
  // Synth throws, and sets a failing exit code, when there are findings. The report says which.
  let failure;
  try { app.synth(); } catch (e) { failure = e; }
  process.exitCode = 0;
  const report = path.join(outdir, 'validation-report.json');
  if (!ran || !fs.existsSync(report)) throw failure ?? new Error(`cdk-nag did not run on ${templateFile}`);
  const plugins = JSON.parse(fs.readFileSync(report, 'utf8')).pluginReports.filter((p) => p.pluginName === 'AwsSolutions');
  fs.rmSync(outdir, { recursive: true });
  return plugins.flatMap((p) => p.violations).flatMap((v) => {
    const [, rule, detail] = /^([^[]+)(?:\[(.*)\])?$/s.exec(v.ruleName);
    return v.violatingConstructs.map((c) => ({ rule, detail, description: v.description, logicalId: c.constructPath.split('/').pop() }));
  });
}

// The line of source most likely to have created a resource: the one that names the deepest part of
// its construct path. Falls back to the top of the stack file.
function locate(root, app, cdkPath) {
  const file = ['lib/stack.ts', 'infra/stack.ts'].map((f) => path.join(app, f)).find((f) => fs.existsSync(path.join(root, f)));
  if (!file) return { file: path.join(app, 'cdk.json'), line: 1 };
  const lines = fs.readFileSync(path.join(root, file), 'utf8').split('\n');
  for (const id of cdkPath.split('/').slice(1).reverse()) {
    const at = lines.findIndex((l) => l.includes(`'${id}'`));
    if (at >= 0) return { file, line: at + 1 };
  }
  return { file, line: 1 };
}

function scanInfrastructure(root, templates) {
  const files = fs.readdirSync(templates, { recursive: true }).filter((f) => f.endsWith('.template.json')).sort();
  if (files.length === 0) throw new Error(`No templates in ${templates}: nothing was scanned`);
  const rules = new Map();
  const results = [];
  for (const f of files) {
    const { Resources: resources = {} } = JSON.parse(fs.readFileSync(path.join(templates, f), 'utf8'));
    for (const v of check(path.join(templates, f))) {
      const cdkPath = resources[v.logicalId]?.Metadata?.['aws:cdk:path'] ?? v.logicalId;
      const { file, line } = locate(root, path.dirname(f), cdkPath);
      rules.set(v.rule, {
        id: v.rule,
        shortDescription: { text: v.description.split(' - ')[0].slice(0, 200) },
        helpUri: DOCS,
        help: { text: `See ${DOCS}` },
        properties: { tags: ['security', 'infrastructure'] },
      });
      results.push({
        ruleId: v.rule,
        level: 'warning',
        message: { text: `${v.description}${v.detail ? ` Finding: ${v.detail}.` : ''} Resource: ${cdkPath}` },
        locations: [{ physicalLocation: { artifactLocation: { uri: file.split(path.sep).join('/') }, region: { startLine: line } } }],
        // Names the resource, not the line, so moving code does not reopen a dismissed finding.
        partialFingerprints: { primaryLocationLineHash: crypto.createHash('sha256').update([v.rule, v.detail, f, cdkPath].join('\n')).digest('hex') },
      });
    }
  }
  const sarif = {
    $schema: 'https://json.schemastore.org/sarif-2.1.0.json',
    version: '2.1.0',
    runs: [{ tool: { driver: { name: 'cdk-nag', informationUri: 'https://github.com/cdklabs/cdk-nag', rules: [...rules.values()] } }, results }],
  };
  return { sarif, files };
}

module.exports = { scanInfrastructure };

if (require.main === module) {
  const [root, templates, output] = process.argv.slice(2);
  if (!output) { console.error('Usage: node infrastructure.js <repository root> <templates directory> <output.sarif>'); process.exit(2); }
  const { sarif, files } = scanInfrastructure(root, templates);
  fs.writeFileSync(output, JSON.stringify(sarif, null, 2));
  console.log(`Scanned ${files.length} templates. Findings are in code scanning.`);
}
