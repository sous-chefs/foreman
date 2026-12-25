# Changelog

## [3.0.0](https://github.com/sous-chefs/foreman/compare/v2.0.1...v3.0.0) (2026-12-25)


### ⚠ BREAKING CHANGES

* Use an HTTPS Foreman API URL with system trust or supply api_ca_file (ca_file on foreman_smartproxy) for private certificates. Temporary opt-out with api_verify_ssl false (verify_ssl false on foreman_smartproxy) logs a warning.

### Bug Fixes

* converge Smart Proxy module paths and restart on settings changes ([#83](https://github.com/sous-chefs/foreman/issues/83)) ([af12e5a](https://github.com/sous-chefs/foreman/commit/af12e5aaef80599866a0e47ae42374f5daa2cedf))
* honour Rails environments and preserve Foreman YAML values ([#82](https://github.com/sous-chefs/foreman/issues/82)) ([87359cd](https://github.com/sous-chefs/foreman/commit/87359cd6da760f34ea790ceea5ff9f8519bbf1a1))
* verify Foreman HTTPS by default and resolve exact proxy registrations ([#84](https://github.com/sous-chefs/foreman/issues/84)) ([a69e644](https://github.com/sous-chefs/foreman/commit/a69e644b720754faeabff8d799dac5328d0577b6))

## [2.0.1](https://github.com/sous-chefs/foreman/compare/v2.0.0...v2.0.1) (2026-12-07)


### Bug Fixes

* **ci:** use the canonical protected-file workflow ([4fcd552](https://github.com/sous-chefs/foreman/commit/4fcd552c27aa40630d763a0cd42458e05fcaacf2))
* configure Foreman proxy using tftp_server ([d582e99](https://github.com/sous-chefs/foreman/commit/d582e99e2f047823b771cec41dc3ce0eef80a102))

## [2.0.0](https://github.com/sous-chefs/foreman/compare/v1.0.0...v2.0.0) (2026-05-06)


### ⚠ BREAKING CHANGES

* migrate Foreman cookbook to custom resources ([#61](https://github.com/sous-chefs/foreman/issues/61))

### Features

* migrate Foreman cookbook to custom resources ([#61](https://github.com/sous-chefs/foreman/issues/61)) ([0c32019](https://github.com/sous-chefs/foreman/commit/0c320197d2c75f68f62c96826937bce8f7d3b1e8))


### Bug Fixes

* **ci:** Update workflows to use release pipeline ([#55](https://github.com/sous-chefs/foreman/issues/55)) ([beef973](https://github.com/sous-chefs/foreman/commit/beef9738b66dae2d9df4de9574f00cc22413b2f4))

## [1.0.0](https://github.com/sous-chefs/foreman/compare/v0.1.12...v1.0.0) (2026-05-06)


### ⚠ BREAKING CHANGES

* migrate Foreman cookbook to custom resources ([#61](https://github.com/sous-chefs/foreman/issues/61))

### Features

* migrate Foreman cookbook to custom resources ([#61](https://github.com/sous-chefs/foreman/issues/61)) ([0c32019](https://github.com/sous-chefs/foreman/commit/0c320197d2c75f68f62c96826937bce8f7d3b1e8))


### Bug Fixes

* **ci:** Update workflows to use release pipeline ([#55](https://github.com/sous-chefs/foreman/issues/55)) ([beef973](https://github.com/sous-chefs/foreman/commit/beef9738b66dae2d9df4de9574f00cc22413b2f4))

## [0.1.12](https://github.com/sous-chefs/foreman/compare/0.1.11...v0.1.12) (2025-10-15)


### Bug Fixes

* **ci:** Update workflows to use release pipeline ([#55](https://github.com/sous-chefs/foreman/issues/55)) ([beef973](https://github.com/sous-chefs/foreman/commit/beef9738b66dae2d9df4de9574f00cc22413b2f4))

## 0.1.2 - *2023-03-02*

* Standardise files with files in sous-chefs/repo-management

## 0.1.1 - *2023-02-14*

* Remove delivery folder

## 0.1.0 - *2022-01-18*

* resolved cookstyle error: providers/smartproxy.rb:52:3 convention: `Style/RedundantCondition`

## 0.0.3 - *2021-08-31*

* Standardise files with files in sous-chefs/repo-management

## 0.0.2 - *2021-06-01*

* Adopted by Sous-Chefs
