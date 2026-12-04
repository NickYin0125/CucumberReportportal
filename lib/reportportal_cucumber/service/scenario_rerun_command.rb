# frozen_string_literal: true

require "shellwords"
require_relative "scenario_links"
require_relative "../presentation/markdown_text"

module ReportportalCucumber
  module Service
    # An opt-in display hint, never a command executed by the SDK.
    module ScenarioRerunCommand
      MAX_COMMAND_BYTES = 1_024

      module_function

      # @param feature_uri [String] Source file expanded against the Cucumber working directory.
      # @param source_root [String] Repository root used when copying the command.
      # @param source [Hash, nil] Trusted scenario metadata from the Cucumber AST.
      # @return [String, nil] Markdown paragraph, omitted when selection or display is ambiguous.
      def build(feature_uri:, source_root:, source:)
        return unless source

        line = case source[:outline]
               when true then source[:example_row_line]
               when false then source[:scenario_line]
               end
        return unless line.is_a?(Integer) && line.positive? && line.bit_length <= 31

        path = ScenarioLinks.relative_source_path(feature_uri, source_root)
        return unless path&.end_with?(".feature") && !path.match?(/[\p{Cc}\p{Cf}\u2028\u2029]/)
        # Prevent a filename from being interpreted as an option or an @rerun file.
        prefix = path.start_with?("-", "@") ? "./" : ""
        selector = "#{prefix}#{path}:#{line}"
        # Keep ordinary paths readable. Escaped spaces in longer whitespace runs
        # also survive a renderer that collapses spaces in inline code.
        argument = selector.include?("  ") ? Shellwords.escape(selector) : "'#{selector.gsub("'") { %q('"'"') }}'"
        command = "bundle exec cucumber #{argument}"
        return if command.bytesize > MAX_COMMAND_BYTES

        width = command.scan(/`+/).map(&:length).max.to_i + 1
        return if width > Presentation::MarkdownText::MAX_FENCE_BYTES
        return unless source_file_inside_root?(source_root, path)

        fence = "`" * width
        "**Run locally** #{fence}#{command}#{fence}"
      rescue ArgumentError, EncodingError, SystemCallError
        nil
      end

      def source_file_inside_root?(root, path)
        root = File.realpath(root)
        file = File.realpath(path, root)
        prefix = root.end_with?("/") ? root : "#{root}/"
        file.start_with?(prefix) && File.file?(file)
      end
      private_class_method :source_file_inside_root?
    end
  end
end
