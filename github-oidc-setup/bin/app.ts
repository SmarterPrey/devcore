import { App } from 'aws-cdk-lib';
import { GithubOidcStack } from '../lib/stack';

const app = new App();
const subjectPrefix: string | undefined = app.node.tryGetContext('subjectPrefix');
new GithubOidcStack(app, 'GithubOidcStack', {
  repo: app.node.tryGetContext('repo') ?? 'SmarterPrey/devcore',
  // GitHub's immutable subject holds the repo name as well as its ID, so assume a rename changes it.
  // Both names are trusted while the repo is renamed to trellis (#41); remove devcore afterwards.
  // Override with -c subjectPrefix=...
  subjectPrefixes: subjectPrefix
    ? [subjectPrefix]
    : ['repo:SmarterPrey@135157929/devcore@1429268110', 'repo:SmarterPrey@135157929/trellis@1429268110'],
  env: { account: process.env.CDK_DEFAULT_ACCOUNT, region: process.env.CDK_DEFAULT_REGION },
});
