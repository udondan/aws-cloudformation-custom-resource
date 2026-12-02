# Contributing

## Setup

You need [mise](https://mise.jdx.dev), which installs the versions of Node.js and Bun from `mise.toml`, the only place where they are pinned. Bun is the package manager. Node.js runs the unit tests, the CDK CLI and the Lambda function. npm is only used to pack and publish the package.

The `Makefile` is the entry point:

```sh
mise install
make install       # bun install for the library and the test app in test/
make install-root  # bun install for the library only, without the test app
make build         # delete compiled *.js and *.d.ts files, then compile with tsc
make eslint        # ESLint with type-checked rules and Prettier
make unit-test     # unit tests with coverage
make package       # check the content of the npm package, publishes nothing
```

`tsc` writes the `.js` and `.d.ts` files next to the `.ts` sources. They are ignored by git.

CI also runs [qlty](https://docs.qlty.sh/cli/quickstart) with the plugins of `.qlty/qlty.toml` and fails a pull request on new code smells against `main`. With qlty installed, check that locally:

```sh
qlty check --all
qlty smells --upstream origin/main
```

## Unit tests

The unit tests in `src/index.test.ts` run offline with `node:test`. They mock `https.request` and `console`. `make unit-test` compiles `src/` and fails if a line, branch or function of `src/index.ts` is not covered. Codecov also requires 100 % for the project and for the lines a pull request changes, so every change to the library needs matching tests.

Run a single test:

```sh
make install-root
bunx tsc -p tsconfig.unit.json
node --test --enable-source-maps --test-name-pattern='<name>' src/index.test.js
```

## The integration test on AWS

`make test` deploys the CDK app in `test/` to the AWS account of your current credentials, in `us-east-1`. It creates the stack `TestStackCustomCloudformationResource` with a Lambda function and the SSM parameter `CustomResourceTestParameter`. It deploys twice, checks that the parameter is at version 2 (so the second deploy ran the update handler), and destroys the stack.

- It creates real resources in your account. Run it only with an account meant for testing, and not in loops.
- Run `make install` first, `make test` installs nothing.
- If a deploy fails, the stack is not destroyed. Remove it with `cd test && make DESTROY`.
- `cd test && make diff`, `make deploy` and `make DESTROY` run the single steps.

`test/lambda/index.ts` is a complete example of a custom resource, and the README points to it. Keep it in step with changes of the API.

In CI, the `Test` job runs `make eslint`, `make test` and `make package` with credentials from GitHub OIDC. The `Queue` job (boarding-gate) lets one run at a time use the AWS account. Pull requests from forks wait in that queue too: the Boarding gate for forks workflow takes the turn for them, because their token is read-only. They get no secrets and no OIDC token, so the `Test` job is skipped for them and the required check passes on the other jobs. To run the AWS test for a pull request from a fork, review its code and push its branch to the repository. On pull requests, the `changes` job decides whether the unit tests and the AWS test run at all. When the code or the deployment starts to depend on another file, add it to that filter in `.github/workflows/test.yml`, or the tests are skipped.

## Package

`make package` checks that the npm package contains exactly 5 files, including `src/index.js` and `src/index.d.ts`. `.npmignore` decides which files are packed. A new source file changes the count, so update the check in the `Makefile` too.

Never run `make publish`. It runs `make package` and then publishes to npm. Only the Publish workflow runs it.

## Commits

Use [conventional commits](https://www.conventionalcommits.org):

- `feat:` and `fix:` only for changes to shipped code (`src/index.ts`) that add a feature or fix broken behavior.
- `build(deps):` for updates of runtime dependencies (`dependencies` in the root `package.json`). The library has none at the moment.
- `chore:` for everything that is not shipped: tooling, CI, config, the test app and dev dependencies (`chore(deps):`).
- `docs:` for documentation.

In `package.json`, use exact versions, without `^` or `~`.

Pull requests are squash merged with their title as the commit message, so the title must be a conventional commit too. The Conventional PR Title workflow checks it.

## Releases

[release-please](https://github.com/googleapis/release-please) opens a release pull request from the commits on `main`. Do not bump versions by hand. A workflow enables auto-merge on the release pull request every Monday. A published release runs the Publish workflow, which publishes the package to npm through trusted publishing.
