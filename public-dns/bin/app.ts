import { App } from 'aws-cdk-lib';
import { PublicDnsStack } from '../lib/stack';

const app = new App();
const domain: unknown = app.node.tryGetContext('domain');
if (typeof domain !== 'string' || !/^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}$/.test(domain)) {
  throw new Error('Pass the domain in lower case, for example: npm run deploy -- -c domain=example.com');
}

// The stack is named after the domain. Changing a zone's name replaces the zone, so a second domain
// must get its own stack and never update the first one.
new PublicDnsStack(app, `PublicDns-${domain.replaceAll('.', '-')}`, {
  domain,
  terminationProtection: true,
  env: { account: process.env.CDK_DEFAULT_ACCOUNT, region: process.env.CDK_DEFAULT_REGION },
});
