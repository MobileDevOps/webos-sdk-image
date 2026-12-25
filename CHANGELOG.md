# Changelog

All notable changes to this project will be documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/). The versions follow the webOS CLI version of the image.

## [Unreleased]

## [3.2.6] - 2026-12-25

### Added

- Image for `linux/amd64` and `linux/arm64`, based on `node:26.15.1-trixie-slim`
- webOS CLI 3.2.6 (`ares-*`) and Enact CLI 7.4.0
- Node.js 26.15.1 with npm, and Yarn and pnpm via Corepack 0.37.0
- `webos-build` command that installs the dependencies, builds plain web apps, apps with a build script and Enact apps, and packages the app and its JS services as `.ipk`

[Unreleased]: https://github.com/MobileDevOps/webos-sdk-image/compare/3.2.6...HEAD
[3.2.6]: https://github.com/MobileDevOps/webos-sdk-image/releases/tag/3.2.6
