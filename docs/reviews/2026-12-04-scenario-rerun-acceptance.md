# Exact Scenario Rerun Acceptance

This local change is based on SDK `v2.0.4`
(`9b13126a2a6cf2a36e8f5465632a9d3d98669651`). Enable the independent
`RP_SCENARIO_RERUN_COMMAND_ENABLED=true` switch and follow the
[GitLab setup guide](../advanced-reporting.md#locate-and-rerun-one-scenario)
if immutable Source links are also needed.

## Acceptance evidence

- The Cucumber 12.0.1 CLI contract ran one ordinary Scenario and a Scenario
  Template with two Examples blocks (two short input rows and one long
  `Expected Message`). Starting Cucumber in a subdirectory still sent
  repository-relative selectors. The mock received HTTP requests for all
  four switch combinations and for both enabled without a commit.
- The CLI contract executed the reported commands with a POSIX shell.
  Each selected exactly one probe value, including paths with spaces,
  an apostrophe and Unicode. The declaration-line control selected three.
  The mock also checked start payloads and finish status: after normalizing
  per-run UUIDs and times, fields other than Description were unchanged.
- The local ReportPortal 26.0.7 sandbox
  [Launch 4275](http://rp-2607.localhost:18080/ui/#superadmin_personal/launches/all/4275)
  finished with three passed scenarios. The ordinary Scenario used line 38;
  the short and long Outline cases used data lines 24 and 35. The API readback
  supplied the commands, and running each with the fixture's normal runner
  arguments produced `1 scenario (1 passed)` without reporting again.
- The browser showed the short summary in List View, and the long table in
  both List View and Item Details. Clicking Source opened the expected URL
  with the immutable commit and `#L35`. Reading the GitHub page in the
  browser was not authorized; the pinned line and file bytes were checked
  against the local Git object instead.

### Short description excerpt (actual API readback)

```markdown
**Examples: First rows · line 24**

**Run locally** `bundle exec cucumber 'spec/fixtures/m3c_links/links.feature:24'`

`case` = `alpha`

### References

[Source](<https://github.com/NickYin0125/CucumberReportportal/blob/9b13126a2a6cf2a36e8f5465632a9d3d98669651/spec/fixtures/m3c_links/links.feature#L24>)
```

### Long description (actual API readback)

```markdown
**Examples: Long value · line 35**

**Run locally** `bundle exec cucumber 'features/presentation_ledger/f14_escaping.feature:35'`

| value |
| --- |
| 12345678901234567890123456789012345678901 |

### References

[Source](<https://github.com/NickYin0125/CucumberReportportal/blob/9b13126a2a6cf2a36e8f5465632a9d3d98669651/features/presentation_ledger/f14_escaping.feature#L35>)
```

## Regression commands

```sh
bundle exec rspec spec/reportportal_cucumber/config_links_spec.rb \
  spec/reportportal_cucumber/service/scenario_links_spec.rb \
  spec/reportportal_cucumber/service/scenario_rerun_command_spec.rb \
  spec/reportportal_cucumber/cucumber spec/reportportal_cucumber/presentation
bundle exec cucumber
```

Ruby 3.3.12 (Linux container) and Ruby 3.4.2 (macOS): 541 RSpec examples,
zero failures per runtime. Offline Cucumber: 7 scenarios and 21 steps,
all passed on each runtime.
