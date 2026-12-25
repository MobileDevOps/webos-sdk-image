# Copilot Instructions

## Project Overview

Docker image to build and package LG webOS TV web apps as `.ipk` files, published as `mobiledevops/webos-sdk-image` on Docker Hub for `linux/amd64` and `linux/arm64`. It is based on the official Node.js image and contains the webOS CLI (`ares-*`), the Enact CLI, and Yarn and pnpm via Corepack. `vega-sdk-image` and `maui-sdk-image` are sibling projects with the same structure.

The image contains the command `webos-build` (source: `bin/webos-build`). It installs the dependencies, builds the app (Enact: `pack-p` or `enact pack -p`, otherwise the `build` script), finds the folder with the `appinfo.json` and the JS services, and runs `ares-package`.

## Conventions

- Pin every version. The npm packages are pinned with `ENV` variables in the `Dockerfile`.
- `ares-package --app-exclude` doesn't work on Linux in webOS CLI 3.2.6. `webos-build` copies the app without the excluded files instead.
- The Enact CLI installs the native TypeScript compiler for all platforms. The Dockerfile removes the ones of other platforms.
- `webos-build` has to work with npm, Yarn and pnpm, and give created files back to the owner of the project folder.
- Don't install files that builds need into `$HOME`: GitHub Actions sets another `HOME` in job containers.

## Testing

- `make lint` runs ShellCheck on the shell scripts
- `make test` builds the image and packages a web app with a JS service, an app with a build script and a new Enact app. It checks the content of the `.ipk` files.

## Important Context

- The Git tag of a release is the image tag and has to be the webOS CLI version. `make release-check` enforces it.
- The version numbers are repeated in `README.md`.
- This project is not affiliated with LG Electronics.
