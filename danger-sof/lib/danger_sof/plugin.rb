# frozen_string_literal: true

module Danger
  # Checks a pull request for debugger calls, focused specs, missing changelog
  # trailers, PR hygiene and migrations.
  #
  # @example Fail on a change without a changelog trailer, except a VERSION bump
  #   sof.check(version_file: "lib/my_app/version.rb")
  #
  # @example Warn only on changes to the public API
  #   sof.check(changelog: :warn, changelog_paths: %w[app/graphql/ lib/client/])
  #
  # @tags changelog, rspec, rails
  class DangerSof < Plugin
    TRAILERS = %w[Added Changed Deprecated Removed Fixed Security].freeze
    TRAILER = /\A(#{TRAILERS.join("|")}):\s*.+/i

    CHANGELOG_EXEMPT = [
      /\Achangelog\.md\z/i,
      /\AREADME/i,
      %r{\A\.github/},
      %r{\A\.vscode/},
      /\A\.rubocop/,
      /\ADangerfile\z/,
      /\A\..*\.ya?ml\z/
    ].freeze

    DEBUGGER = /\b(debugger|binding\.pry|binding\.irb)\b/
    FOCUSED_TEST =
      /\A\s*(RSpec\.)?[fx](it|specify|example|describe|context|feature|scenario)\b(?![:.]|\s*=)/

    def check(changelog: :fail, changelog_paths: nil, changelog_exempt: CHANGELOG_EXEMPT,
      version_file: nil, skip_labels: [], skip_markers: [], focused_tests: true,
      pr_size: true, schema: true, pr_description: false, missing_tests: false)
      skip = skipped?(skip_labels, skip_markers)
      needs_changelog = changelog_needed?(changelog_paths, changelog_exempt, version_file)
      print_debug_info(skip, needs_changelog) if ENV["CI"] || ENV["DEBUG_DANGER"]

      check_debugger
      check_focused_tests if focused_tests
      check_changelog(changelog, changelog_paths) if changelog && needs_changelog && !skip
      check_work_in_progress
      check_pr_description if pr_description
      check_missing_tests if missing_tests && !skip
      check_pr_size if pr_size
      check_schema if schema
      check_migrations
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

    def skipped?(labels, markers)
      return true if github.pr_author.match?(/\[bot\]\z|\Adependabot/)
      return true if github.pr_labels.intersect?(labels)

      markers = markers.map(&:downcase)
      git.commits.any? do |commit|
        message = commit.message.downcase
        markers.any? { |marker| message.include?(marker) }
      end
    end

    def changelog_trailer?
      git.commits.any? { |commit| commit.message.split("\n").any? { |line| line.match?(TRAILER) } }
    end

    def changelog_needed?(paths, exempt, version_file)
      files = changed_files + git.deleted_files
      return false if version_bump?(files, version_file)

      files.any? do |file|
        (paths.nil? || file.start_with?(*paths)) && exempt.none? { |pattern| file.match?(pattern) }
      end
    end

    def version_bump?(files, version_file)
      return false unless version_file && files == [version_file]

      patch = git.diff_for_file(version_file)&.patch || ""
      patch.match?(/^\+.*VERSION\s*=/) && patch.match?(/^-.*VERSION\s*=/)
    end

    def check_changelog(severity, paths)
      return if changelog_trailer?

      public_send(severity, paths ? changelog_paths_message(paths) : changelog_message)
    end

    def changelog_message
      "Please include a changelog trailer in your commit message for your changes.\n\n" \
      "Add a trailer in the format `Type: description` where Type is one of: " \
      "#{TRAILERS.join(", ")}\n\n" \
      "Example commit message:\n" \
      "```\n" \
      "Fix the date filter\n\n" \
      "Fixed: The date filter includes its end date\n" \
      "```"
    end

    def changelog_paths_message(paths)
      "This PR changes #{paths.map { |path| "`#{path}`" }.join(" or ")} without a changelog " \
      "trailer. If a consumer will notice the change, end a commit message with " \
      "`Type: description`, where Type is one of: #{TRAILERS.join(", ")}."
    end

    def print_debug_info(skip, needs_changelog)
      ui.puts [
        "=" * 60,
        "Danger Debug Information",
        "=" * 60,
        "Modified files: #{git.modified_files.to_a.inspect}",
        "Added files: #{git.added_files.to_a.inspect}",
        "Skip checks?: #{skip}",
        "Changelog trailer exists?: #{changelog_trailer?}",
        "Changelog needed?: #{needs_changelog}",
        "=" * 60
      ].join("\n")
    end

    def check_work_in_progress
      warn("PR is marked as Work in Progress") if github.pr_title.match?(/\bWIP\b/i)
    end

    def check_pr_description
      return if github.pr_body.to_s.strip.length >= 10

      warn("PR description is empty or very short. " \
           "A brief summary helps reviewers understand the context.")
    end

    def check_missing_tests
      specs, others = changed_files.partition { |file| file.match?(%r{(\A|/)spec/}) }
      return unless specs.empty? && others.any? { |file| file.start_with?("app/", "lib/") }

      warn("Changes to `app/` or `lib/` without corresponding test changes. " \
           "Consider adding or updating specs.")
    end

    def check_pr_size
      lines = git.lines_of_code
      if lines > 500
        warn("This PR is large (#{lines} lines). Consider breaking it into smaller PRs.")
      elsif lines > 300
        warn("This PR is getting large (#{lines} lines). Consider if it can be split.")
      end
    end

    def migrations_added?
      git.added_files.any? { |file| file.start_with?("db/migrate/") }
    end

    def check_schema
      return unless migrations_added? && !git.modified_files.include?("db/schema.rb")

      warn("Migration added without updating db/schema.rb. If this migration changes the " \
           "schema, run `bin/rails db:migrate` and commit the changes.")
    end

    def check_migrations
      return unless migrations_added?

      message("Database migration(s) added. Remember to:\n" \
              "- Run migrations in development and test\n" \
              "- Update seeds if needed\n" \
              "- Consider backward compatibility")
    end
  end
end
