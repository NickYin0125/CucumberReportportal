# frozen_string_literal: true

require "spec_helper"
require "open3"
require "rbconfig"
require "shellwords"
require "tmpdir"
require_relative "../../support/cucumber12_wire_server"

RSpec.describe "Scenario rerun from the ReportPortal description" do
  SDK = File.expand_path("../../..", __dir__).freeze
  FIXTURE = File.join(SDK, "spec/fixtures/scenario_rerun").freeze
  COMMIT = "9b13126a2a6cf2a36e8f5465632a9d3d98669651"
  TEMPLATE = "https://gitlab.example.test/team/project/-/blob/{commit}/{path}#L{line}"
  FEATURE = "ui tests/features/caf\u00e9's clearing.feature"
  SCENARIO_LINES = { "Open a normal case" => 3, "Process alpha" => 14, "Process beta" => 15, "Process gamma" => 19 }.freeze
  PROBE_VALUES = %w[ordinary alpha beta gamma].freeze

  it "sends one precise selector per scenario and preserves wire identity with either switch" do
    Dir.mktmpdir("rp-scenario-rerun-") do |root|
      FileUtils.mkdir_p(File.join(root, File.dirname(FEATURE)))
      FileUtils.cp(File.join(FIXTURE, "rerun.feature"), File.join(root, FEATURE))
      FileUtils.cp(File.join(FIXTURE, "steps.rb"), File.join(root, "probe_steps.rb"))
      File.write(File.join(root, "cucumber.yml"), "default: --require probe_steps.rb --format progress\n")
      off, links, rerun, both, without_commit = [
        [false, false, COMMIT], [true, false, COMMIT], [false, true, COMMIT],
        [true, true, COMMIT], [true, true, nil]
      ].map { |source, command, commit| report(root, source: source, command: command, commit: commit) }

      off.zip(links, rerun, both, without_commit, SCENARIO_LINES.values, PROBE_VALUES) do |baseline, link, command, combined, missing, line, value|
        entry = combined.fetch("description")
        selector = "#{FEATURE}:#{line}"
        url = "https://gitlab.example.test/team/project/-/blob/#{COMMIT}/ui%20tests/features/caf%C3%A9%27s%20clearing.feature#L#{line}"
        [link, command, combined, missing].each do |item|
          expect(stable_payload(item)).to eq(stable_payload(baseline))
        end
        source_text = value == "ordinary" ? "Source" : "line #{line}"
        source_link = "[#{source_text}](<#{url}>)"
        expect(link.fetch("description")).to include(source_link)
        expect(link.fetch("description")).not_to include("Run locally")
        expect(command.fetch("description")).not_to include("References")
        expect(entry.scan(url).size).to eq(1)
        expect(entry).not_to include("References")
        expect(missing.fetch("description")).to eq(command.fetch("description"))
        expect(baseline.fetch("description")).not_to include("References", "Run locally")
        display_command = entry[/^```\n(bundle exec cucumber [^\n]+)\n```$/, 1]
        expect(display_command).not_to be_nil
        expect(Shellwords.split(display_command)).to eq(["bundle", "exec", "cucumber", selector])

        if value == "ordinary"
          expect(entry).to start_with("This scenario has no Examples table.\n\n**Run locally** \u00b7 #{source_link}\n\n")
          expect(link.fetch("description")).to end_with("\n\n#{source_link}")
        else
          block = value == "gamma" ? "Long responses" : "Short responses"
          params = value == "gamma" ? "| case | Expected Message |" : "`case` = `#{value}`"
          expect(entry).to include("**Examples: #{block} \u00b7 #{source_link}**\n\n#{params}")
          expect(entry.index(params)).to be < entry.index("**Run locally**\n\n```")
          expect(command.fetch("description")).to include("**Examples: #{block} \u00b7 line #{line}**")
        end

        execute_command(root, display_command, [value])
      end

      selector = Shellwords.escape("#{FEATURE}:7")
      execute_command(root, "bundle exec cucumber #{selector}", %w[alpha beta gamma])
    end
  end

  def clean_env
    ENV.keys.grep(/\A(?:RP_|CUCUMBER_|TEST_ENV_NUMBER)/).to_h { |key| [key, nil] }.merge(
      "BUNDLE_GEMFILE" => File.join(SDK, "Gemfile"), "CUCUMBER_PUBLISH_QUIET" => "true", "NO_COLOR" => "1"
    )
  end

  def report(root, source:, command:, commit:)
    server = Cucumber12QA::WireServer.new
    env = clean_env.merge(
      "RP_ENDPOINT" => server.endpoint, "RP_PROJECT" => "qa", "RP_API_KEY" => Cucumber12QA::WireServer::TOKEN,
      "RP_CLIENT_JOIN" => "false", "RP_FAIL_ON_REPORTING_ERROR" => "true", "RP_REQUIRE_COMPLETE_REPORTING" => "true",
      "RP_SCENARIO_LINKS_ENABLED" => source.to_s, "RP_SCENARIO_RERUN_COMMAND_ENABLED" => command.to_s,
      "RP_SOURCE_ROOT" => root, "RP_SOURCE_URL_TEMPLATE" => TEMPLATE, "RP_SOURCE_COMMIT" => commit
    )
    output, error, status = Open3.capture3(
      env, RbConfig.ruby, "-I#{File.join(SDK, 'lib')}", Gem.bin_path("cucumber", "cucumber"),
      "--no-profile", "--require", File.join(SDK, "lib/reportportal_cucumber.rb"),
      "--require", File.join(FIXTURE, "steps.rb"), "--format", "progress",
      "--format", "ReportPortal::Cucumber::Formatter", "--out", File.join(root, "rp.out"),
      FEATURE.delete_prefix("ui tests/"), chdir: File.join(root, "ui tests")
    )
    expect(status.success?).to be(true), output + error
    wire = server.snapshot
    expect(wire.fetch("errors")).to be_empty
    items = wire.fetch("items")
    scenarios = items.values.select { |item| item["type"] == "STEP" && item["hasStats"] }
    expect(scenarios.map { |item| item.fetch("name") }).to eq(SCENARIO_LINES.keys.map { |name| "Scenario: #{name}" })
    expect(items.values).to all(satisfy { |item| item.dig("finish", "status") == "passed" })
    expect(wire.fetch("launches").values.first.dig("finish", "status")).to eq("passed")
    expect(wire.fetch("logs").map { |log| log["message"] }).to include(*PROBE_VALUES.map { |value| "RERUN_PROBE=#{value}" })
    scenarios
  ensure
    server&.stop
  end

  def stable_payload(item)
    item.except("description", "uuid", "startTime", "launchUuid", "parentUuid", "finish").merge(
      "finish" => item.fetch("finish").except("endTime", "launchUuid")
    )
  end

  def execute_command(root, command, values)
    probe_output = File.join(root, "executed")
    File.write(probe_output, "")
    env = clean_env.merge("RP_ENABLED" => "false", "RERUN_PROBE_OUTPUT" => probe_output)
    output, error, status = Open3.capture3(env, "/bin/sh", "-c", command, chdir: root)
    expect(status.success?).to be(true), output + error
    expect(output).to match(/^#{values.length} scenarios? \(#{values.length} passed\)/)
    expect(File.readlines(probe_output, chomp: true)).to eq(values)
  end
end
