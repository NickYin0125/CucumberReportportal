# Scenario Rerun Description V2

The [initial Scenario rerun implementation](2026-12-04-scenario-rerun-acceptance.md)
remains the selection and wire baseline. This change only reorganizes the
Scenario description. See the [GitLab setup and local profile guide](../advanced-reporting.md#locate-and-rerun-one-scenario)
to enable the two independent switches.

## Live ReportPortal

[Launch 4276](http://rp-2607.localhost:18080/ui/#superadmin_personal/launches/all/4276)
contained three passing cases. All three layouts were inspected in List View
and Item Details. The immutable Source target on the short Examples heading
was clicked and opened the expected commit and `#L24`. The ordinary case showed
its original prose and Rule, then **Run locally** and **Source** on one label
line above the code block. No Source-only References heading was shown.

The [narrow-window Launch 4277](http://rp-2607.localhost:18080/ui/#superadmin_personal/launches/all/4277/43688)
used a 370-character command (including a space, apostrophe and non-ASCII
filename). At a 1024 CSS-pixel viewport, the fenced command wrapped within the
code block in both views. The document scroll width remained 1024; code-block
scroll and client widths matched in List View (315 pixels) and Item Details
(376 pixels). Copying from the List View code block produced the exact
command in one line. Execution with the fixture's normal options returned
one passed scenario and two passed steps.

### Short parameter (API readback excerpt)

~~~markdown
**Examples: First rows · [line 24](<https://github.com/NickYin0125/CucumberReportportal/blob/9b13126a2a6cf2a36e8f5465632a9d3d98669651/spec/fixtures/m3c_links/links.feature#L24>)**

`case` = `alpha`

**Run locally**

```
bundle exec cucumber 'spec/fixtures/m3c_links/links.feature:24'
```
~~~

### Long parameter (API readback)

~~~markdown
**Examples: Long value · [line 35](<https://github.com/NickYin0125/CucumberReportportal/blob/9b13126a2a6cf2a36e8f5465632a9d3d98669651/features/presentation_ledger/f14_escaping.feature#L35>)**

| value |
| --- |
| 12345678901234567890123456789012345678901 |

**Run locally**

```
bundle exec cucumber 'features/presentation_ledger/f14_escaping.feature:35'
```
~~~

## Regression Commands

```sh
bundle exec rspec spec/reportportal_cucumber/config_links_spec.rb \
  spec/reportportal_cucumber/service/scenario_links_spec.rb \
  spec/reportportal_cucumber/service/scenario_rerun_command_spec.rb \
  spec/reportportal_cucumber/cucumber spec/reportportal_cucumber/presentation
bundle exec cucumber
```

The CLI contract compares the normalized start requests and item/Launch
completion status, tests both switches independently and jointly, and executes
all four captured selectors. Referring to the Outline declaration as a
control selects all three Examples rows. The M3C link fixtures cover CI Run
and TMS sibling links independently of the newly positioned Source link.

Ruby 3.3.12 (Linux container) and 3.4.2 (macOS), both with Cucumber 12.0.1:
542 targeted RSpec examples, zero failures per runtime. Both offline Cucumber
runs passed 7 scenarios and 21 steps.

## Changed Files

- `cucumber/formatter.rb` arranges scenario prose, the Examples heading and
  parameters, the command, and remaining references.
- `service/scenario_links.rb` supplies validated links without requiring the
  legacy References layout. `service/scenario_rerun_command.rb` returns the
  same selector as shell text for the formatter to display.
- Formatter and API contract specs: `ledger_outline_spec.rb`,
  `m3c_links_formatter_spec.rb`, `m3c_links_integration_spec.rb`, and
  `scenario_rerun_integration_spec.rb`. Selector specs:
  `scenario_rerun_command_spec.rb`.
- `docs/advanced-reporting.md` documents where to click, copy, and rerun.
