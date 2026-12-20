# AGENTS.md

Instructions for coding agents. `CLAUDE.md` is a symlink to this file.

Read [CONTRIBUTING.md](CONTRIBUTING.md) before you change anything: its rules for setup, tests and commits apply to agents too.

Run `mise run hooks` before the first commit to install the git hooks from `.githooks` (see Setup in CONTRIBUTING.md for what they check). Never bypass them with `--no-verify`.

## Project

`aws-cloudformation-custom-resource` is a small npm library that helps Lambda functions implement CloudFormation custom resources. All library code is in `src/index.ts`. It has no runtime dependencies and uses only Node's `https` module.

## Build and CI

Tasks are defined in `mise.toml` (`mise tasks` lists them); longer logic is in `scripts/`. `bun run build` just calls `mise run build`. The root and the `test/` workspace share one `bun.lock`. `mise run install-root` installs only the root package (`--filter`); the `unit`, coverage and publish jobs use it, and the `package` task depends on it. `mise run unit-test` compiles with `tsconfig.unit.json` (only `src/**/*.ts`, so the dependencies of the `test/` app are not needed) and runs `src/index.test.js` with built-in coverage; the inline source maps map it back to `src/index.ts`, and it writes `lcov.info`.

In `.github/workflows/test.yml`, every job except `coverage` and `required` waits for boarding-gate and fails if it failed: while another run holds the turn, the branch likely needs a rebase anyway. Runs of forks get their turn from `.github/workflows/boarding-gate-forks.yml` (`workflow_run`, writable token): it must never check out or run the pull request's code. The `Test` job is skipped for forks, which get no secrets or OIDC token. Never use `pull_request_target` to give forks the AWS role. `unit` uploads `lcov.info` to Codecov via OIDC on pull requests, and the `Test` job (AWS deploy) only runs if `unit` passed. `coverage` waits for the `codecov/project` and `codecov/patch` checks. `.github/workflows/coverage-main.yml` uploads coverage on pushes to `main`, so pull requests have a base to compare against. The `actions` job runs actionlint (with shellcheck) and zizmor, pinned in `mise.toml`. The publish job runs in the `npm` GitHub Environment and authenticates with npm trusted publishing (OIDC); there is no npm token.

## Build output

`tsc` has no `outDir`. `.js` and `.d.ts` files are written next to the `.ts` sources and are gitignored. `package.json` `main`/`types` point to `src/index.js`/`src/index.d.ts`. `.npmignore` ignores everything except `*.js`/`*.d.ts` and excludes `test` and the compiled `*.test.*` files. Adding another source file to the package changes the file count and breaks the `package` task (`scripts/check-package.sh` expects exactly 5 files).

## Architecture (`src/index.ts`)

- `CustomResource<ResourceProperties>` takes the Lambda `event`, `context`, an optional `callback`, and the create/update/delete handlers (`HandlerFunction`, which returns `Promise<void>`). The constructor overloads are told apart by argument count: 5 arguments means an async handler, 6 means the callback style. The Lambda Node.js 24 runtime removed callback handlers, so async handlers `return resource.done()`, a promise that settles once the response is sent. **The constructor calls `handle()` from a `setTimeout`**, so callers can run `setLogger()`, `setNoEcho()`, etc. synchronously right after constructing it.
- `handle()` picks the handler from `event.RequestType`, starts a timeout timer that sends `FAILED` 1s before `context.getRemainingTimeInMillis()` runs out, and on resolve/reject calls `sendResponse()`. That function clears the timer, PUTs the JSON response to `event.ResponseURL` via `https`, then resolves `done()` and calls the callback if there is one. `done()` also resolves after a `FAILED` response and only rejects if the response can't be sent.
- The physical resource ID falls back in this order: explicit `setPhysicalResourceId()` (seeded from `event.PhysicalResourceId`), then `ResourceProperties.name`, then `context.logStreamName`.
- `resource.properties` is a two-level `Proxy` over `event.ResourceProperties`. Each property exposes `.value`, `.before` (from `OldResourceProperties`), and `.changed` (a `JSON.stringify` comparison).
- Response values (`addResponseValue`) are string-only on purpose, because CloudFormation turns everything into strings.
- Logging goes through the `Logger` interface. `StandardLogger` defaults to `LogLevel.warn`, and users can plug in their own logger.
- `Event`, `Context`, and `Callback` types are defined locally, not imported from `@types/aws-lambda`.

## Test app (`test/`)

A Bun workspace (root `package.json` `workspaces`) with its own `package.json`; its tasks are the `test:*` tasks in the root `mise.toml`, which set `AWS_REGION` from `[vars] aws_region`. There is no separate lockfile, the root `bun.lock` covers it. It depends on the library through `"aws-cloudformation-custom-resource": "workspace:*"`, a symlink to the repo root, so it always uses the freshly built `src/index.js`. `cdk.json` runs the CDK app directly with `bun bin/app.ts`, no ts-node. `test/lambda/index.ts` is a full usage example (an SSM parameter custom resource with tags, bundled by `NodejsFunction`/esbuild). `test/lib/parameter.ts` is the CDK construct that wires it up.

## Conventions

- ESLint enforces `@typescript-eslint/naming-convention`. AWS/CloudFormation PascalCase keys are wrapped in `/* eslint-disable @typescript-eslint/naming-convention */` blocks. Unused variables must start with `_`. Use template literals instead of string concatenation (`prefer-template`).
- Dependencies are updated by Renovate with the shared config that `renovate.json` extends.
- Actions maintained by GitHub (`actions/*`, `github/*`) are referenced by version tag, and our own actions and reusable workflows (`udondan/*`) by major tag, so every release reaches this repo without update PRs. All other actions are pinned to a full commit SHA with a `# vX.Y.Z` comment. zizmor (`.github/zizmor.yml`) fails CI otherwise.
