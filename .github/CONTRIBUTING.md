# Contributing

Thank you for your interest in contributing! Please follow the [code of conduct](CODE_OF_CONDUCT.md).

## Development setup

You need Docker, `make` and [ShellCheck](https://www.shellcheck.net). The image builds natively on amd64 and arm64.

1. Fork and clone the repository
2. Create a branch from `master`
3. Check the shell scripts: `make lint`
4. Build the image and package the sample apps: `make test`

`make test` creates a new Enact app, so it needs internet access.

## Update the versions

Dependabot updates the Node.js base image and the GitHub Actions. Update the npm packages by hand:

1. Set `WEBOS_CLI_VERSION` in the [Dockerfile](../Dockerfile) to `npm view @webos-tools/cli version`.
2. Set `ENACT_CLI_VERSION` to `npm view @enact/cli version`, and `COREPACK_VERSION` to `npm view corepack version`.
3. Check that the Node.js version of the base image fits `npm view @webos-tools/cli engines` and `npm view @enact/cli engines`.
4. Run `make test`.
5. Update the versions in `README.md` and `CHANGELOG.md`.

## Pull requests

- Discuss larger changes in an issue first
- Add your change to `CHANGELOG.md` under `[Unreleased]`
- The shell scripts have to pass `make lint`
- The image has to build and pass `make test`

## Release

Maintainers push a Git tag with the webOS CLI version, for example `3.2.6`. The release workflow stops if the tag doesn't match the Dockerfile or the tests fail. It builds each architecture on its own runner and publishes the image for `linux/amd64` and `linux/arm64` with this tag and as `latest` to Docker Hub.
