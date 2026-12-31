# frozen_string_literal: true

require "lint_roller"

module RuboCop
  module SOF
    class Plugin < LintRoller::Plugin
      def about
        LintRoller::About.new(
          name: "rubocop-sof",
          version: VERSION,
          homepage: "https://github.com/SOFware/sof-gems/tree/main/rubocop-sof",
          description: "RuboCop cops shared across SOFware apps."
        )
      end

      def supported?(context)
        context.engine == :rubocop
      end

      def rules(_context)
        LintRoller::Rules.new(
          type: :path,
          config_format: :rubocop,
          value: File.expand_path("../../../config/default.yml", __dir__)
        )
      end
    end
  end
end
