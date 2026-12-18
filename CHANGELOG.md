# Changelog

## Unreleased
- report local supervisor startup errors before waiting for a peer
- exclude incompatible Core and TLC versions from CI matrices
- report the last connection or handshake failure when retries time out
- reject incompatible Core and SXL versions before connecting
- use TLC 1.0.15 for the Core 3.1.5 Docker smoke test
- check for emergency stage zero only where TLC defines it for inactive routes
- allow alarms before the supervisor acknowledges the initial aggregated status in Core 3.1.4–3.2.2
- omit `aTs` from alarm acknowledgement requests
- report unexpected terminal signal priority states immediately instead of waiting for a timeout
- clarify the assertion message when a site stays connected without watchdogs

## 0.4.0
- validate test configurations against the selected Core and SXL versions before connecting, and report missing settings by name
- extend `config check` to accept multiple files and directories, and check bundled device configurations in CI
- move bundled device configurations to `config/sites/` and `config/supervisors/`
- apply `--core` to auto-started sites and preserve their configured SXL version lists when testing SXL hints
- check that `AggregatedStatus` omits `fP` and `fS` for Core 3.3.0 and later
- fix message buffer tests to identify replayed updates by their timestamps even when fresh updates arrive first after reconnection
- stop tests when prerequisite assertions fail and fix a race when checking signal priority state changes for `M0022`
- run curated Core and SXL version combinations, with full matrices nightly
- describe conformance tests using Given/When/Then steps
- remove obsolete generated documentation pages during deployment to prevent duplicate index entries

## 0.3.3
- update subscription test to ensure we actually receive periodid updates
- add operational equipment safety note to the documentation

## 0.3.2
- include the example validator configuration and test fixtures in Docker images
- add a Docker smoke-test workflow that runs a connection test
- update Docker documentation
- add a safety note about testing operational equipment to the README

## 0.3.1
- use canonical three-component RSMP Core and SXL versions internally
- preserve legacy two-component Core and SXL strings when configuring local test nodes
- update the rsmp gem

## 0.3.0
- adapt validator helpers and conformance tests to the rsmp gem's new result model
- abort the current test after operation failures or unexpected exceptions
- fix Core 3.2.0 connection-sequence tests advertising the noncanonical version 3.2
- skip log uploads and compliance-result updates when Ruby setup fails in workflows
- update the rsmp gem

## 0.2.2
- exit with a failure status without showing a backtrace for connection errors

## 0.2.1
- ensure traffic light mode tests reset the controller to normal control
- use decoded boolean and integer values in emergency route tests
- update dependencies

## 0.2.0
- add cli options, replacing env variables, update workflows accordingly
- add config validation and compliance report output
- update simulator configs and workflows
- update rsmp gem, which includes updated schemas for all core/sxl versions

## 0.1.1
- stop requiring bundler from the executable

## 0.1.0
- package the validator as the `rsmp-validator` gem with the `rsmp-validator` executable
- migrate the conformance test suite from RSpec to sus
- move reusable validator support code into `lib/rsmp/validator`
- ship conformance tests and simulator configs with the gem
- add support for RSMP Core 3.3.0
- update default examples and workflows to use the current `rsmp` gem and Core 3.3.0 configuration style
- replace the old RSpec/YARD documentation pipeline with the sus test documentation generator
