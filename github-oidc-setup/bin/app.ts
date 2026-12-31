import { App } from 'aws-cdk-lib';
import { GithubOidcStack } from '../lib/stack';

const app = new App();
new GithubOidcStack(app, 'GithubOidcStack', {
  repo: app.node.tryGetContext('repo') ?? 'SmarterPrey/trellis',
  // GitHub's immutable subject holds the repo name as well as its ID, so a rename changes it:
  // deploy trust for the new name before renaming. Override with -c subjectPrefix=...
  subjectPrefix: app.node.tryGetContext('subjectPrefix') ?? 'repo:SmarterPrey@135157929/trellis@1429268110',
  env: { account: process.env.CDK_DEFAULT_ACCOUNT, region: process.env.CDK_DEFAULT_REGION },
});
