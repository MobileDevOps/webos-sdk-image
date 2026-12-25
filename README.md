![webOS TV Docker Image: package web apps for LG Smart TVs with one command](docs/images/social-preview.png)

# Docker image for webOS TV

[![Build](https://github.com/MobileDevOps/webos-sdk-image/actions/workflows/staging.yaml/badge.svg)](https://github.com/MobileDevOps/webos-sdk-image/actions/workflows/staging.yaml)
[![Docker image version](https://img.shields.io/docker/v/mobiledevops/webos-sdk-image?sort=semver&label=version)](https://hub.docker.com/r/mobiledevops/webos-sdk-image/tags)
[![Docker pulls](https://img.shields.io/docker/pulls/mobiledevops/webos-sdk-image)](https://hub.docker.com/r/mobiledevops/webos-sdk-image)
[![License: MIT](https://img.shields.io/github/license/MobileDevOps/webos-sdk-image)](LICENSE)

Package your [webOS TV](https://webostv.developer.lge.com) web app for LG Smart TVs in your CI pipeline, without installing the webOS CLI. The image contains the webOS CLI, the Enact CLI and Node.js, and creates the `.ipk` package with one command.

It works with plain web apps, with apps that a build script creates (React, Vue, Vite and others), with [Enact](https://enactjs.com) apps, with JS services, and with npm, Yarn and pnpm. The image runs natively on `linux/amd64` and `linux/arm64`.

## Quick start

Run this in the root folder of your webOS TV app:

```sh
docker run --rm \
  -v "$PWD:/home/mobiledevops/app" \
  -v /home/mobiledevops/app/node_modules \
  mobiledevops/webos-sdk-image:3.2.6 \
  webos-build
```

You get the package, ready for the LG Seller Lounge or `ares-install`:

```text
com.example.myapp_1.0.0_all.ipk
```

The second `-v` keeps the `node_modules` folder of the container in a temporary volume. Your own `node_modules` folder doesn't change, because it can contain programs that only run on your operating system.

### You don't have a webOS TV app yet?

Create one from LG's template with the image:

```sh
docker run --rm -v "$PWD:/home/mobiledevops/app" \
  mobiledevops/webos-sdk-image:3.2.6 \
  ares-generate -t basic -p "id=com.example.myapp" -p "title=My App" myapp
```

`ares-generate -l` lists all templates, for example `hosted_webapp` and `js_service`.

## Package your app with `webos-build`

`webos-build` runs all steps from the source code to the package:

1. Installs the dependencies from your lock file with npm, Yarn or pnpm, if the app has a build step. Without a lock file in the app folder, it installs them in the root folder of the npm, Yarn or pnpm workspace that the app is part of.
2. Builds the app: Enact apps with their `pack-p` script or `enact pack -p`, other apps with the `build` script of `package.json`. Apps without `package.json` or without a build script are packaged as they are.
3. Finds the app: `dist` for Enact apps, otherwise the first of `dist`, `build`, `out`, `www` and the root folder that contains an `appinfo.json`
4. Finds the JS services: all folders with a `services.json`, up to three levels below the current folder
5. Creates the `.ipk` package with `ares-package` and lists it

`webos-build` leaves out the files and folders in the app folder that start with a dot, like `.git` and `.env`, the `node_modules` folder of a source folder, `.ipk` files and the folders of the services and of the output. Add `"requiredACG": []` to your `appinfo.json` if your app doesn't call Luna APIs, LG's [ACG guide](https://webostv.developer.lge.com/develop/guides/acg-guide) explains why.

| Option | Description |
|---|---|
| `--app <folder>` | Folder with the `appinfo.json` of the app |
| `--service <folder>` | Folder of a JS service, can be repeated. Replaces the services that `webos-build` finds |
| `--no-services` | Doesn't add JS services to the package |
| `--app-version <x.y.z>` | Version of the package, for example `1.0.$BUILD_NUMBER`. Your `appinfo.json` doesn't change |
| `--exclude <pattern>` | Leaves out matching files and folders of the app, for example `"*.map"`, can be repeated |
| `--output <folder>` | Folder for the `.ipk` file, default: current folder |
| `--script <name>` | Uses another script of your `package.json`, for example `build:tv` |
| `--skip-install` | Doesn't install the dependencies |
| `--skip-build` | Doesn't install the dependencies and doesn't build the app |
| `-- <arguments>` | Passes all further arguments to `ares-package`, for example `-- --no-minify`. Options that change the name of the package, like `--pkgversion`, aren't possible |

`ares-package` minifies the JavaScript files of the app and the services. Add `-- --no-minify` if your build already does it.

You can also run every step yourself. `node`, `npm`, `yarn`, `pnpm`, `enact` and all `ares-*` commands work as usual in the image.

### Enact apps

Enact copies the `appinfo.json` of the root folder or of `webos-meta` into `dist`. The templates of `enact create` don't contain one, so add it once:

```sh
ares-generate -t webappinfo -p "id=com.example.myapp" -p "title=My App" webos-meta
```

Put the `icon.png` (80×80) and `largeIcon.png` (130×130) files that it names into `webos-meta`, and commit the folder.

### JS services

A JS service is a folder with `services.json` and `package.json`, for example from `ares-generate -t js_service -s com.example.myapp.service service`. Its ID has to start with the ID of the app. `webos-build` installs the `dependencies` of a service into the package, unless the service has a `node_modules` folder.

## What's inside

| Component | Version |
|---|---|
| webOS CLI (`@webos-tools/cli`) | 3.2.6 |
| Enact CLI (`@enact/cli`) | 7.4.0 |
| Node.js | 26.15.1 LTS |
| npm | 11.21.3 |
| Yarn, pnpm | version of your app, via [Corepack](https://github.com/nodejs/corepack) 0.37.0 |
| Git | 2.47 |
| Base image | `node:26.15.1-trixie-slim` (Debian 13) |

The image doesn't contain the webOS TV emulator or the simulator. Test your app on your own machine or on a TV.

### Tags

[Image tags](https://hub.docker.com/r/mobiledevops/webos-sdk-image/tags) follow the webOS CLI version. `latest` points to the most recent release. Use a version in your CI, so that a new release doesn't change your build.

## Use it in your CI

### GitHub Actions

```yaml
# .github/workflows/build.yaml
name: Build

on: push

jobs:
  build:
    runs-on: ubuntu-latest
    container: mobiledevops/webos-sdk-image:3.2.6
    steps:
      - uses: actions/checkout@v7
      - run: webos-build --app-version "1.0.${{ github.run_number }}"
      - uses: actions/upload-artifact@v7
        with:
          name: ipk
          path: "*.ipk"
```

[Running jobs in a container](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/run-jobs-in-a-container)

### GitLab CI/CD

```yaml
# .gitlab-ci.yml
image: mobiledevops/webos-sdk-image:3.2.6

stages:
  - build

package:
  stage: build
  script:
    - webos-build
  artifacts:
    paths:
      - "*.ipk"
```

[Docker executor](https://docs.gitlab.com/runner/executors/docker/)

### CircleCI

```yaml
# .circleci/config.yml
version: 2.1

jobs:
  build:
    docker:
      - image: mobiledevops/webos-sdk-image:3.2.6
    steps:
      - checkout
      - run:
          name: webOS build
          command: webos-build --output ipk
      - store_artifacts:
          path: ipk

workflows:
  build:
    jobs:
      - build
```

[Docker execution environment](https://circleci.com/docs/guides/execution-managed/using-docker/)

## Solve common problems

| Message | Solution |
|---|---|
| `No appinfo.json in …` | Run `webos-build` in the root folder of your app, or set the folder with `--app` |
| `No appinfo.json in … or …/webos-meta` | Add an `appinfo.json` to your Enact app, see [Enact apps](#enact-apps) |
| `Found more than one appinfo.json` | Set the app with `--app <folder>` |
| `The specified path does not exist <largeIcon.png>` | Add the icon files that your `appinfo.json` names |
| `npm ci` can only install packages when your `package.json` and `package-lock.json` are in sync | Run `npm install` and commit the changed `package-lock.json` |
| `ERR_PNPM_IGNORED_BUILDS` | pnpm asks you to allow the install scripts of your dependencies. Run `pnpm approve-builds` once and commit the changed file. |

## Development

| Command | Description |
|---|---|
| `make build` | Builds the image for the architecture of your machine |
| `make lint` | Checks the shell scripts with [ShellCheck](https://www.shellcheck.net) |
| `make test` | Builds the image and uses it to package [sample apps](test/run.sh) |
| `make run` | Opens a shell in the image |
| `make social-preview` | Renders the [image](docs/images/social-preview.html) at the top of this page with Google Chrome |

Every pull request builds and tests the image on amd64 and arm64. Pushing a Git tag publishes the image to Docker Hub.

Contributions are welcome. Please read the [contributing guide](.github/CONTRIBUTING.md) and the [code of conduct](.github/CODE_OF_CONDUCT.md) first. The [changelog](CHANGELOG.md) lists all changes.

## License

The files in this repository are under the [MIT](LICENSE) license.

The image contains the [webOS CLI](https://github.com/webos-tools/cli) and the [Enact CLI](https://github.com/enactjs/cli), both under the Apache License 2.0, and Node.js. This project is not affiliated with LG Electronics. LG and webOS are trademarks of LG Electronics Inc.
