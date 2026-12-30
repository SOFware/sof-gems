# frozen_string_literal: true

module Danger
  # Checks a pull request for debugger calls and focused specs.
  #
  # @example Run every check
  #   sof.check
  #
  # @tags rspec, rails
  class DangerSof < Plugin
    DEBUGGER = /\b(debugger|binding\.pry|binding\.irb)\b/
    FOCUSED_TEST =
      /\A\s*(RSpec\.)?[fx](it|specify|example|describe|context|feature|scenario)\b(?![:.]|\s*=)/

    def check(focused_tests: true)
      check_debugger
      check_focused_tests if focused_tests
    rescue => e
      fail("Error in Dangerfile execution: #{e.message}\n\n#{e.backtrace.first(5).join("\n")}")
    end

    private

    def changed_files
      (git.modified_files + git.added_files).to_a
    end

    def added_lines(file)
      patch = git.diff_for_file(file)&.patch || ""
      patch.each_line
        .select { |line| line.start_with?("+") && !line.start_with?("+++") }
        .map { |line| line.delete_prefix("+") }
    end

    def files_adding(pattern, files)
      files.select { |file| added_lines(file).any? { |line| line.match?(pattern) } }
    end

    def bullets(files)
      files.map { |file| "- `#{file}`" }.join("\n")
    end

    def check_debugger
      files = files_adding(DEBUGGER, changed_files.select { |file| file.end_with?(".rb") })
      return if files.empty?

      fail("Debugger statement(s) found in the diff. Please remove before merging:\n" \
           "#{bullets(files)}")
    end

    def check_focused_tests
      specs = changed_files.select { |file| file.match?(%r{(\A|/)spec/.*\.rb\z}) }
      files = files_adding(FOCUSED_TEST, specs)
      return if files.empty?

      fail("Focused or skipped test(s) found in the diff. " \
           "These will silently skip other tests in CI:\n#{bullets(files)}")
    end
  end
end
