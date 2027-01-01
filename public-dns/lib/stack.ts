import { CfnOutput, Fn, RemovalPolicy, Stack, StackProps, aws_route53 as route53 } from 'aws-cdk-lib';
import { Construct } from 'constructs';

export interface PublicDnsStackProps extends StackProps {
  readonly domain: string;
}

// The public hosted zone for one domain. A domain has one live zone, so this stack has no stages.
export class PublicDnsStack extends Stack {
  constructor(scope: Construct, id: string, props: PublicDnsStackProps) {
    super(scope, id, props);

    const zone = new route53.PublicHostedZone(this, 'Zone', {
      zoneName: props.domain,
      comment: 'Managed by the public-dns CDK app',
    });
    // Deleting the zone would stop the website and email. A new zone also gets different name
    // servers, so the registrar would have to be changed again.
    zone.applyRemovalPolicy(RemovalPolicy.RETAIN);

    new CfnOutput(this, 'HostedZoneId', { value: zone.hostedZoneId });
    new CfnOutput(this, 'NameServers', { value: Fn.join(' ', zone.hostedZoneNameServers!) });
  }
}
