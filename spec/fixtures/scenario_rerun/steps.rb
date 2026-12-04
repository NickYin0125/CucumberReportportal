# frozen_string_literal: true

Given("the rerun probe records {string}") do |value|
  @rerun_value = value
  rp_log("RERUN_PROBE=#{value}") if respond_to?(:rp_log)
  File.open(ENV.fetch("RERUN_PROBE_OUTPUT"), "a") { |file| file.puts(value) } if ENV["RERUN_PROBE_OUTPUT"]
end

Then("the rerun probe sees {string}") do |message|
  raise "empty rerun probe" if @rerun_value.empty? || message.empty?
end
