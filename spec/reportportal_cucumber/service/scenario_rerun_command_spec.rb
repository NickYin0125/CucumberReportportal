# frozen_string_literal: true

require "spec_helper"
require "shellwords"
require "tmpdir"

RSpec.describe ReportportalCucumber::Service::ScenarioRerunCommand do
  around do |example|
    Dir.mktmpdir do |root|
      @root = root
      example.run
    end
  end

  def build(path, **source)
    described_class.build(feature_uri: path, source_root: @root, source: source)
  end

  def create_feature(name)
    File.join(@root, name).tap { |path| File.write(path, "") }
  end

  it "uses the declaration line for plain scenarios and the data line for outlines" do
    path = create_feature("normal case.feature")
    expect(build(path, outline: false, scenario_line: 7))
      .to eq("**Run locally** `bundle exec cucumber 'normal case.feature:7'`")
    expect(build(path, outline: true, scenario_line: 7, example_row_line: 18))
      .to eq("**Run locally** `bundle exec cucumber 'normal case.feature:18'`")
  end

  it "does not fall back to the outline declaration, guess at the shape, or accept an invalid line" do
    path = create_feature("normal.feature")
    [nil, 0, -2, "18", 3.4, 2**31].each do |line|
      expect(build(path, outline: true, scenario_line: 7, example_row_line: line)).to be_nil
      expect(build(path, outline: false, scenario_line: line)).to be_nil
    end
    expect(build(path, scenario_line: 7)).to be_nil
  end

  it "preserves special characters in exactly one selector, with a safe Markdown delimiter" do
    filename = "-caf\u00e9's `sample` & $(false) 1.feature"
    rendered = build(create_feature(filename), outline: false, scenario_line: 9)
    expect(rendered).to start_with("**Run locally** ``")
    expect(Shellwords.split(rendered.delete_prefix("**Run locally** ``").delete_suffix("``")))
      .to eq(["bundle", "exec", "cucumber", "./#{filename}:9"])
  end

  it "preserves two consecutive spaces without relying on the renderer's whitespace rules" do
    filename = "two  spaces.feature"
    rendered = build(create_feature(filename), outline: false, scenario_line: 9)
    expect(Shellwords.split(rendered.delete_prefix("**Run locally** `").delete_suffix("`")).last)
      .to eq("#{filename}:9")
  end

  it "omits missing or invalid files, including paths outside the root and symlink escapes" do
    Dir.mktmpdir do |outside|
      file = File.join(outside, "case.feature")
      File.write(file, "")
      File.symlink(file, File.join(@root, "escape.feature"))
      [
        file, File.join(@root, "escape.feature"), File.join(@root, "missing.feature"),
        File.join(@root, "../case.feature"), File.join(@root, "%2e%2e/case.feature"),
        create_feature("not a feature.txt"), create_feature("invisible\u202E.feature"),
        create_feature("`" * 33 + ".feature")
      ].each { |path| expect(build(path, outline: false, scenario_line: 9)).to be_nil }
    end
  end

  it "omits commands exceeding the display limit, without generating a truncated selector" do
    relative = (["d" * 200] * 6 + ["case.feature"]).join("/")
    expect(File).not_to receive(:realpath)
    expect(build(File.join(@root, relative), outline: false, scenario_line: 9)).to be_nil
  end
end
