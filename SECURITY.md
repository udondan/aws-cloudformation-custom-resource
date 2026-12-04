# Security

## Reporting a vulnerability

Please report vulnerabilities privately through [GitHub security advisories](https://github.com/udondan/aws-cloudformation-custom-resource/security/advisories/new), not in a public issue.

## Scope

aws-cloudformation-custom-resource is a library for Lambda functions that implement CloudFormation custom resources. It has no runtime dependencies. It reads the request event that CloudFormation passes to the function, calls your create, update or delete handler, and sends the result with an HTTPS `PUT` to the pre-signed `ResponseURL` of the event. It makes no other requests and stores nothing. The library needs no credentials. Your handlers use the rights of the Lambda execution role.

### Logs

The resource properties of a custom resource can contain secrets. What the library logs depends on the log level:

- At `info` and `debug`, it logs the whole request event, including `ResourceProperties`, `OldResourceProperties` and the pre-signed `ResponseURL`, and the whole response, including the response values.
- At the default level `warn`, it logs only errors.
- When a handler fails, the error is written to the log with `console.log` at every level, and its message is sent to CloudFormation as the reason of the failure, where it appears in the stack events.

Logs go to CloudWatch Logs of the Lambda function. Use `debug` or `info` only for resources without secrets, or set a logger of your own with `setLogger()`.

`setNoEcho(true)` masks the response values when they are read with `Fn::GetAtt`. It does not remove them from the logs.
