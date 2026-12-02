<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/udondan/aws-cloudformation-custom-resource/main/.github/assets/banner-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/udondan/aws-cloudformation-custom-resource/main/.github/assets/banner-light.svg">
  <img alt="aws-cloudformation-custom-resource" src="https://raw.githubusercontent.com/udondan/aws-cloudformation-custom-resource/main/.github/assets/banner-light.svg">
</picture>

[![npm version](https://img.shields.io/npm/v/aws-cloudformation-custom-resource)][npm]
[![npm](https://img.shields.io/npm/dt/aws-cloudformation-custom-resource)][npm]
[![Test](https://github.com/udondan/aws-cloudformation-custom-resource/actions/workflows/test.yml/badge.svg?branch=main)][ci]
[![codecov](https://codecov.io/gh/udondan/aws-cloudformation-custom-resource/graph/badge.svg)][codecov]
[![Maintainability](https://qlty.sh/gh/udondan/projects/aws-cloudformation-custom-resource/maintainability.svg)][qlty]
[![License](https://img.shields.io/github/license/udondan/aws-cloudformation-custom-resource)][license]

> [!NOTE]
> Unofficial community project. Not affiliated with, endorsed or authorized by Amazon Web Services (AWS).

Helper for managing custom AWS CloudFormation resources in a Lambda function.

## Usage

You can find a complete example in the [test](https://github.com/udondan/aws-cloudformation-custom-resource/tree/main/test) directory.

The use of generics is optional. If no `ResourceProperties` is passed to the `Event` and `CustomResource`, the default type is `Records<string, string>`.

Basic usage:

```typescript
import {
  Context,
  CustomResource,
  Event,
  Logger,
} from 'aws-cloudformation-custom-resource';

export interface ResourceProperties {
  name: string;
}

export const handler = async function (
  event: Event<ResourceProperties>,
  context: Context,
): Promise<void> {
  const resource = new CustomResource<ResourceProperties>(
    event,
    context,
    createResource,
    updateResource,
    deleteResource,
  );

  // resolves once the response was sent to CloudFormation
  return resource.done();
};

function createResource(
  resource: CustomResource<ResourceProperties>,
  log: Logger,
): Promise<void> {
  return new Promise(function (resolve, reject) {
    log.log('Hello from create');

    // Every custom resource requires a physical ID.
    // Either you can pass a `name` parameter to the lambda function
    // (accessed via `resource.properties.name`)
    // or you can manually set the ID:
    resource.setPhysicalResourceId('some-physical-resource-id');

    // you can return values from the Lambda function:
    resource.addResponseValue('Foo', 'bar');

    doSomethingWith(resource.properties.name.value).then(resolve).catch(reject);
  });
}

function updateResource(
  resource: CustomResource<ResourceProperties>,
  log: Logger,
): Promise<void> {
  log.log('Hello from update');
  return new Promise(function (resolve, reject) {
    resource.addResponseValue('Foo', 'bar');

    if (resource.properties.name.changed) {
      doSomethingWith(resource.properties.name.value)
        .then(resolve)
        .catch(reject);
    } else {
      resolve();
    }
  });
}

function deleteResource(
  resource: CustomResource<ResourceProperties>,
  log: Logger,
): Promise<void> {
  log.log('Hello from delete');
  return new Promise(function (resolve, reject) {
    // do stuff
    resolve();
  });
}
```

The Node.js 24 Lambda runtime and later only support async handlers. On older runtimes you can still use a callback-based handler by passing the callback as the third argument:

```typescript
export const handler = function (
  event: Event<ResourceProperties>,
  context: Context,
  callback: Callback,
) {
  new CustomResource<ResourceProperties>(
    event,
    context,
    callback,
    createResource,
    updateResource,
    deleteResource,
  );
};
```

By default only errors are logged. You can change the log level or use another logging library:

```typescript
import {
  CustomResource,
  LogLevel,
  StandardLogger,
} from 'aws-cloudformation-custom-resource';

const logger = new StandardLogger(LogLevel.debug);

const resource = new CustomResource(
  event,
  context,
  createResource,
  updateResource,
  deleteResource,
);

resource.setLogger(logger);
```

## Security and contributing

See [SECURITY.md](https://github.com/udondan/aws-cloudformation-custom-resource/blob/main/SECURITY.md) for how to report a vulnerability and what the library logs, and [CONTRIBUTING.md](https://github.com/udondan/aws-cloudformation-custom-resource/blob/main/CONTRIBUTING.md) for setup, tests and commit rules.

## Disclaimer

This is an unofficial, independent open-source project and is not affiliated with, funded or endorsed by Amazon Web Services, Inc. or its affiliates. AWS, AWS CloudFormation, AWS Lambda and the names of other AWS services are trademarks of Amazon.com, Inc. or its affiliates. The names are used only to describe compatibility. Use at your own risk.

[npm]: https://www.npmjs.com/package/aws-cloudformation-custom-resource
[ci]: https://github.com/udondan/aws-cloudformation-custom-resource/actions/workflows/test.yml
[codecov]: https://codecov.io/gh/udondan/aws-cloudformation-custom-resource
[license]: https://github.com/udondan/aws-cloudformation-custom-resource/blob/main/LICENSE
[qlty]: https://qlty.sh/gh/udondan/projects/aws-cloudformation-custom-resource
