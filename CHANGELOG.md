# Changelog

## Unreleased
- Select compatible TLC versions explicitly in the Docker connection smoke tests.
- Restore current UTC after the standalone M0104 clock-setting test.
- Check for S0006 stage zero when all emergency routes are disabled only from TLC 1.1.0.
- Check the initial aggregate acknowledgement by message ID and allow startup alarms to interleave on legacy Core connections.
- Test M0014 with the plan, band and extension values specified in the site test configuration.
- Allow five seconds for command responses and functional position changes when testing the gem TLC simulator.
- Use the incoming reconnect Watchdog to time buffered updates for the selected component.
- Omit the site event timestamp from the supervisor's alarm acknowledgement request.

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
