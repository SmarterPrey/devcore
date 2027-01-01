# public-dns

Creates the public Route 53 hosted zone for one domain. An administrator deploys it by hand, once for each domain. The pipeline does not deploy it, so it has no `deploy.json` and no stages.

A hosted zone costs about $0.50 a month, plus a small charge for queries.

## Deploy

```bash
npm ci
npm run check
npm run synth
AWS_REGION=us-east-1 npm run deploy -- -c domain=<DOMAIN> --profile <PROFILE>
```

The `NameServers` output lists the four name servers Route 53 assigned.

**Creating the zone does not change what visitors or email see.** The domain keeps using its current DNS provider until its name servers are changed at the registrar. Before changing them, copy every record that is still needed into the zone, and compare the answers from both providers. A missing mail record stops email.

## Protection

- The stack has termination protection.
- The zone is kept if it is removed from the stack or the stack is deleted. It then keeps billing until someone deletes it in Route 53.
- The stack is named after the domain, so deploying a second domain never replaces the first.
