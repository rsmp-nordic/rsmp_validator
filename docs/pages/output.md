---
layout: page
title: Reporting
permalink: /reporting/
parent: Getting Started
nav_order: 5
---


# Reporting

## Sus Output
When you run tests, sus reports the results. By default sus shows a compact progress indicator and a summary at the end.

## Compliance JSON

`bundle exec rsmp-validator run test/site --report-json compliance.json` writes a machine-readable report.
The `test_outcomes` object maps each executed test's ID to `passed`, `failed`, `errored`, or `skipped`.
For example, `test/site/core/message_buffer_spec.rb#Site::Core#Message Buffer#sends status updates timestamped during the communication outage` identifies one test across runs even if its line number changes.
IDs include the file, enclosing descriptions and test name. Repeated sibling names receive suffixes such as `@2`.
An absent ID means the report supplies no outcome for that test. Older reports omit `test_outcomes` entirely.
Use `test_outcomes` to count individual tests by outcome. The existing `summary` fields follow Sus's aggregate counts, which can include a skipped example in both `passed_count` and `skipped_count`.

### Plain RSMP traffic

Each report includes a `traffic` object with `received` and `sent` totals from the validator’s perspective.
Counting starts with the initial connection check and continues through teardown, including reconnects, acknowledgements and watchdogs. Logging settings do not affect the counts. If startup aborts before the suite runs, the validator does not write a report.

Each direction contains:

| Field | Meaning |
| --- | --- |
| `messages` | Number of messages with an identifiable JSON `type`, including messages rejected by validation. |
| `bytes` | Total bytes read or written by the plain RSMP protocol, including delimiters and unparseable input. |
| `by_type` | Per-type `count`, `payload_bytes`, `min_payload_bytes` and `max_payload_bytes`, measured on the original JSON without its delimiter. |

For the average payload size of a type, sum its `payload_bytes` across reports and divide by its summed `count`. Older reports omit `traffic`.

## RSMP Log output
RSMP messages exchanged during testing can optionally be logged. Use the `--log` flag with the `rsmp-validator` executable to enable RSMP logging:

```
# Print RSMP log to stdout (interleaved with test output)
% bundle exec rsmp-validator run test/site --log

# Write RSMP log to a file
% bundle exec rsmp-validator run test/site --log-path logs/rsmp.log
```

With `--log-path <path>`, RSMP messages are written to the specified file and sus output continues to the console.

The log shows each RSMP message with timestamp, port number, site id, and the message content:

```
    2021-07-07T13:08:49.347Z                              Starting supervisor on port 13111
> Waiting for site to connect
    2021-07-07T13:08:49.410Z 53786                        Site connected from 127.0.0.1:53786
    2021-07-07T13:08:49.427Z 53786    RN+SI0001     5087  Received Version message for site RN+SI0001 {"mType":"rSMsg","type":"Version",...}
    2021-07-07T13:08:49.457Z 53786    RN+SI0001           Sent MessageAck for Version 5087 {"mType":"rSMsg","type":"MessageAck",...}
```

When using the auto node feature, auto node output is interleaved with the validator's output. Use the `prefix` log option in the auto node config to distinguish between sources.

## Sentinel Warnings
Sometimes invalid messages are received that are not directly related to the currently executing test. For example, alarms or statuses can be received at any time. If such messages do not conform to the RSMP JSON schema, a sentinel warning will be recorded and shown in the test output.

## Following logs during testing
If you direct RSMP logs to a file with `--log-path <path>`, you can use the `tail` command in a separate terminal window to follow the output as tests are running:

```
% tail -f logs/rsmp.log
```

## Equipment Log
Typically, the equipment you test also produces one or more internal log files. In case tests fail, it's often useful to have access to these these log files.

## Documenting Test Results
The recommended way to document the result of a test run is to collect the following:

- Validator version, including the specific git commit
- Validator config for the equipment tested
- Version of the equipment, including relevant OS, software and hardware
- Configuration in the equipment
- Sus test output
- RSMP log file (if `--log-path <path>` was used)
- Log file(s) from the equipment
