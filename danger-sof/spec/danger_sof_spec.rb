# frozen_string_literal: true

RSpec.describe Danger::DangerSof do
  subject(:dangerfile) { testing_dangerfile }

  let(:report) { dangerfile.status_report }
  let(:modified) { [] }
  let(:added) { [] }
  let(:deleted) { [] }
  let(:patches) { {} }
  let(:commit_messages) { ["Add the thing\n\nAdded: the thing"] }
  let(:title) { "Add the thing" }
  let(:body) { "Adds the thing the team asked for." }
  let(:labels) { [] }
  let(:author) { "octocat" }
  let(:lines_of_code) { 10 }

  before do
    allow(dangerfile.git).to receive_messages(
      modified_files: Danger::FileList.new(modified),
      added_files: Danger::FileList.new(added),
      deleted_files: Danger::FileList.new(deleted),
      lines_of_code: lines_of_code,
      commits: commit_messages.map { |message| double(message: message) }
    )
    allow(dangerfile.git).to receive(:diff_for_file) do |file|
      patches[file] && double(patch: patches[file])
    end
    allow(dangerfile.github).to receive_messages(
      pr_title: title, pr_body: body, pr_labels: labels, pr_author: author
    )
  end

  def patch(file, added: [], removed: [], context: [])
    [
      "diff --git a/#{file} b/#{file}", "--- a/#{file}", "+++ b/#{file}", "@@ -1,2 +1,2 @@",
      *context.map { |line| " #{line}" },
      *removed.map { |line| "-#{line}" },
      *added.map { |line| "+#{line}" }
    ].join("\n")
  end

  it "is reached as sof in a Dangerfile" do
    expect(dangerfile.sof).to be_a(described_class)
  end

  it "reports nothing for a clean PR" do
    dangerfile.sof.check

    expect(report.values_at(:errors, :warnings, :messages)).to all(be_empty)
  end

  it "reports an error raised in a check as a failure" do
    allow(dangerfile.git).to receive(:modified_files).and_raise("boom")

    dangerfile.sof.check

    expect(report[:errors]).to contain_exactly(start_with("Error in Dangerfile execution: boom"))
  end

  describe "debugger statements" do
    context "when Ruby files add debugger, binding.pry and binding.irb" do
      let(:modified) { %w[app/a.rb lib/b.rb] }
      let(:added) { %w[spec/c_spec.rb] }
      let(:patches) do
        {
          "app/a.rb" => patch("app/a.rb", added: ["    debugger"]),
          "lib/b.rb" => patch("lib/b.rb", added: ["binding.pry"]),
          "spec/c_spec.rb" => patch("spec/c_spec.rb", added: ["  binding.irb"])
        }
      end

      it "fails listing each file" do
        dangerfile.sof.check

        expect(report[:errors]).to eq([
          "Debugger statement(s) found in the diff. Please remove before merging:\n" \
          "- `app/a.rb`\n- `lib/b.rb`\n- `spec/c_spec.rb`"
        ])
      end
    end

    context "when the debugger call is removed or unchanged" do
      let(:modified) { %w[app/a.rb] }
      let(:patches) do
        {"app/a.rb" => patch("app/a.rb", removed: ["debugger"], context: ["binding.pry"])}
      end

      it "passes" do
        dangerfile.sof.check

        expect(report[:errors]).to be_empty
      end
    end

    context "when a file is named debugger.rb" do
      let(:added) { %w[lib/debugger.rb] }
      let(:patches) { {"lib/debugger.rb" => patch("lib/debugger.rb", added: ["module Tools"])} }

      it "passes" do
        dangerfile.sof.check

        expect(report[:errors]).to be_empty
      end
    end

    context "when a Ruby file adds a longer name containing debugger" do
      let(:modified) { %w[config/puma.rb] }
      let(:patches) do
        {"config/puma.rb" => patch("config/puma.rb", added: ["remote_debugger_port 9229"])}
      end

      it "passes" do
        dangerfile.sof.check

        expect(report[:errors]).to be_empty
      end
    end

    context "when a non-Ruby file adds a debugger call" do
      let(:modified) { %w[app/views/show.html.erb] }
      let(:patches) do
        {"app/views/show.html.erb" => patch("show.html.erb", added: ["<% debugger %>"])}
      end

      it "passes" do
        dangerfile.sof.check

        expect(report[:errors]).to be_empty
      end
    end
  end

  describe "focused or skipped specs" do
    context "when spec files add fit, RSpec.fdescribe and xscenario" do
      let(:modified) { %w[spec/a_spec.rb sdk/spec/b_spec.rb spec/features/c_spec.rb] }
      let(:patches) do
        {
          "spec/a_spec.rb" => patch("spec/a_spec.rb", added: ['  fit "works" do']),
          "sdk/spec/b_spec.rb" => patch("b_spec.rb", added: ["RSpec.fdescribe Foo do"]),
          "spec/features/c_spec.rb" => patch("c_spec.rb", added: ['  xscenario("x") { }'])
        }
      end

      it "fails listing each file" do
        dangerfile.sof.check

        expect(report[:errors]).to eq([
          "Focused or skipped test(s) found in the diff. " \
          "These will silently skip other tests in CI:\n" \
          "- `spec/a_spec.rb`\n- `sdk/spec/b_spec.rb`\n- `spec/features/c_spec.rb`"
        ])
      end

      it "passes with focused_tests: false" do
        dangerfile.sof.check(focused_tests: false)

        expect(report[:errors]).to be_empty
      end
    end

    context "when a spec uses fit in a string, a hash key, a variable or a longer name" do
      let(:modified) { %w[spec/a_spec.rb] }
      let(:patches) do
        {
          "spec/a_spec.rb" => patch("spec/a_spec.rb", added: [
            '  it "makes the column fit" do', "      fit: true,", "    fit = width / 2",
            "    fitted = true"
          ])
        }
      end

      it "passes" do
        dangerfile.sof.check

        expect(report[:errors]).to be_empty
      end
    end

    context "when a file outside spec/ adds a focus-like call" do
      let(:modified) { %w[lib/layout.rb] }
      let(:patches) { {"lib/layout.rb" => patch("lib/layout.rb", added: ["  fit(width)"])} }

      it "passes" do
        dangerfile.sof.check

        expect(report[:errors]).to be_empty
      end
    end
  end

  describe "changelog trailer" do
    let(:modified) { %w[app/models/user.rb] }
    let(:commit_messages) { ["Rename the user scope"] }
    let(:changelog_failure) do
      "Please include a changelog trailer in your commit message for your changes.\n\n" \
      "Add a trailer in the format `Type: description` where Type is one of: " \
      "Added, Changed, Deprecated, Removed, Fixed, Security\n\n" \
      "Example commit message:\n```\nFix the date filter\n\n" \
      "Fixed: The date filter includes its end date\n```"
    end

    it "fails when a change has no trailer" do
      dangerfile.sof.check

      expect(report[:errors]).to eq([changelog_failure])
    end

    it "passes with changelog: false" do
      dangerfile.sof.check(changelog: false)

      expect(report[:errors]).to be_empty
    end

    context "when any commit carries a trailer, in any case" do
      let(:commit_messages) { ["Rename the user scope", "Tidy\n\nfixed: the user scope"] }

      it "passes" do
        dangerfile.sof.check

        expect(report[:errors]).to be_empty
      end
    end

    context "when a trailer type appears mid-line" do
      let(:commit_messages) { ["Stop showing Fixed: on the user badge"] }

      it "fails" do
        dangerfile.sof.check

        expect(report[:errors]).to eq([changelog_failure])
      end
    end

    context "when only exempt paths change" do
      let(:modified) do
        %w[CHANGELOG.md README.md .github/CODEOWNERS .vscode/settings.json .rubocop.yml
          Dangerfile .standard.yml]
      end

      it "passes" do
        dangerfile.sof.check

        expect(report[:errors]).to be_empty
      end
    end

    context "when only a file is deleted" do
      let(:modified) { [] }
      let(:deleted) { %w[app/models/legacy.rb] }

      it "fails" do
        dangerfile.sof.check

        expect(report[:errors]).to eq([changelog_failure])
      end
    end

    context "when only the version file's VERSION changes" do
      let(:modified) { %w[config/application.rb] }
      let(:patches) do
        {
          "config/application.rb" => patch("config/application.rb",
            removed: ['  VERSION = "1.2.0"'], added: ['  VERSION = "1.3.0"'])
        }
      end

      it "passes when that file is the version_file" do
        dangerfile.sof.check(version_file: "config/application.rb")

        expect(report[:errors]).to be_empty
      end

      it "fails without a version_file" do
        dangerfile.sof.check

        expect(report[:errors]).to eq([changelog_failure])
      end

      context "when another file changes too" do
        let(:modified) { %w[config/application.rb app/models/user.rb] }

        it "fails" do
          dangerfile.sof.check(version_file: "config/application.rb")

          expect(report[:errors]).to eq([changelog_failure])
        end
      end
    end

    {
      "adds" => {added: ["  config.time_zone = 'CST'"]},
      "removes" => {removed: ["  config.time_zone = 'UTC'"]}
    }.each do |change, extra|
      context "when the version file bumps VERSION and #{change} another line" do
        let(:modified) { %w[config/application.rb] }
        let(:patches) do
          {
            "config/application.rb" => patch("config/application.rb",
              removed: ['  VERSION = "1.2.0"', *extra[:removed]],
              added: ['  VERSION = "1.3.0"', *extra[:added]])
          }
        end

        it "fails" do
          dangerfile.sof.check(version_file: "config/application.rb")

          expect(report[:errors]).to eq([changelog_failure])
        end
      end
    end

    context "when the version file changes something other than VERSION" do
      let(:modified) { %w[config/application.rb] }
      let(:patches) do
        {
          "config/application.rb" => patch("config/application.rb",
            removed: ["  config.time_zone = 'UTC'"], added: ["  config.time_zone = 'CST'"])
        }
      end

      it "fails" do
        dangerfile.sof.check(version_file: "config/application.rb")

        expect(report[:errors]).to eq([changelog_failure])
      end
    end

    context "with changelog_exempt" do
      let(:options) { {changelog_exempt: [%r{\Adocs/}]} }
      let(:modified) { %w[docs/guide.md] }

      it "passes a change it exempts" do
        dangerfile.sof.check(**options)

        expect(report[:errors]).to be_empty
      end

      context "when a change only the default patterns exempt" do
        let(:modified) { %w[README.md] }

        it "fails" do
          dangerfile.sof.check(**options)

          expect(report[:errors]).to eq([changelog_failure])
        end
      end
    end

    context "with skip_labels and skip_markers" do
      let(:options) { {skip_labels: ["skip-changelog"], skip_markers: ["[skip changelog]"]} }

      {
        "a commit has a skip marker in any case" => {commit_messages: ["Tidy [Skip Changelog]"]},
        "the PR has a skip label" => {labels: ["skip-changelog"]}
      }.each do |situation, overrides|
        context "when #{situation}" do
          overrides.each { |name, value| let(name) { value } }

          it "passes" do
            dangerfile.sof.check(**options)

            expect(report[:errors]).to be_empty
          end
        end
      end
    end

    context "when the PR has a label and a marker it was not given" do
      let(:labels) { ["skip-changelog"] }
      let(:commit_messages) { ["Tidy [skip changelog]"] }

      it "fails" do
        dangerfile.sof.check

        expect(report[:errors]).to eq([changelog_failure])
      end
    end

    {
      "a bot opened the PR" => {author: "github-actions[bot]"},
      "Dependabot opened the PR" => {author: "dependabot-preview"}
    }.each do |situation, overrides|
      context "when #{situation}" do
        overrides.each { |name, value| let(name) { value } }

        it "passes" do
          dangerfile.sof.check

          expect(report[:errors]).to be_empty
        end
      end
    end

    context "with changelog_paths and changelog: :warn" do
      let(:options) { {changelog: :warn, changelog_paths: %w[app/graphql/ sdk/lib/]} }

      it "passes a change outside those paths" do
        dangerfile.sof.check(**options)

        expect(report.values_at(:errors, :warnings)).to all(be_empty)
      end

      context "when a change is inside them" do
        let(:modified) { %w[app/models/user.rb sdk/lib/sdk/client.rb] }

        it "warns naming the paths" do
          dangerfile.sof.check(**options)

          expect(report).to include(errors: [], warnings: [
            "This PR changes `app/graphql/` or `sdk/lib/` without a changelog trailer. " \
            "If a consumer will notice the change, end a commit message with " \
            "`Type: description`, where Type is one of: " \
            "Added, Changed, Deprecated, Removed, Fixed, Security."
          ])
        end
      end
    end
  end

  describe "work in progress" do
    context "when the title says WIP" do
      let(:title) { "[WIP] Add the thing" }

      it "warns" do
        dangerfile.sof.check

        expect(report[:warnings]).to eq(["PR is marked as Work in Progress"])
      end
    end

    context "when WIP is part of a word" do
      let(:title) { "Wipe stale sessions" }

      it "passes" do
        dangerfile.sof.check

        expect(report[:warnings]).to be_empty
      end
    end
  end

  describe "PR description" do
    let(:body) { "Fixes it" }
    let(:short_warning) do
      "PR description is empty or very short. " \
      "A brief summary helps reviewers understand the context."
    end

    it "is not checked by default" do
      dangerfile.sof.check

      expect(report[:warnings]).to be_empty
    end

    it "warns on a short description with pr_description: true" do
      dangerfile.sof.check(pr_description: true)

      expect(report[:warnings]).to eq([short_warning])
    end

    context "when the description is blank" do
      let(:body) { " \n" * 6 }

      it "warns with pr_description: true" do
        dangerfile.sof.check(pr_description: true)

        expect(report[:warnings]).to eq([short_warning])
      end
    end

    context "when the description has ten characters" do
      let(:body) { "Fixes the." }

      it "passes with pr_description: true" do
        dangerfile.sof.check(pr_description: true)

        expect(report[:warnings]).to be_empty
      end
    end
  end

  describe "missing tests" do
    let(:modified) { %w[app/models/user.rb] }
    let(:missing_warning) do
      "Changes to `app/` or `lib/` without corresponding test changes. " \
      "Consider adding or updating specs."
    end

    it "is not checked by default" do
      dangerfile.sof.check

      expect(report[:warnings]).to be_empty
    end

    it "warns on an app/ change without a spec change with missing_tests: true" do
      dangerfile.sof.check(missing_tests: true)

      expect(report[:warnings]).to eq([missing_warning])
    end

    %w[spec/tools_spec.rb lib/widgets/spec/tools_spec.rb].each do |spec|
      context "when a lib/ change comes with #{spec}" do
        let(:modified) { %w[lib/tools.rb] }
        let(:added) { [spec] }

        it "passes with missing_tests: true" do
          dangerfile.sof.check(missing_tests: true)

          expect(report[:warnings]).to be_empty
        end
      end
    end

    context "when only files outside app/ and lib/ change" do
      let(:modified) { %w[config/routes.rb] }

      it "passes with missing_tests: true" do
        dangerfile.sof.check(missing_tests: true)

        expect(report[:warnings]).to be_empty
      end
    end

    context "when the PR has a skip label" do
      let(:labels) { ["skip-changelog"] }

      it "passes with missing_tests: true" do
        dangerfile.sof.check(missing_tests: true, skip_labels: ["skip-changelog"])

        expect(report[:warnings]).to be_empty
      end
    end
  end

  describe "PR size" do
    {
      300 => [],
      301 => ["This PR is getting large (301 lines). Consider if it can be split."],
      500 => ["This PR is getting large (500 lines). Consider if it can be split."],
      501 => ["This PR is large (501 lines). Consider breaking it into smaller PRs."]
    }.each do |size, warnings|
      context "with #{size} changed lines" do
        let(:lines_of_code) { size }

        it "warns #{warnings.empty? ? "nothing" : "once"}" do
          dangerfile.sof.check

          expect(report[:warnings]).to eq(warnings)
        end
      end
    end

    context "with pr_size: false" do
      let(:lines_of_code) { 501 }

      it "passes" do
        dangerfile.sof.check(pr_size: false)

        expect(report[:warnings]).to be_empty
      end
    end
  end

  describe "migrations" do
    let(:added) { %w[db/migrate/20261230000000_add_rank_to_users.rb] }
    let(:schema_warning) do
      "Migration added without updating db/schema.rb. If this migration changes the schema, " \
      "run `bin/rails db:migrate` and commit the changes."
    end

    it "reminds about migrations and warns when db/schema.rb is unchanged" do
      dangerfile.sof.check

      expect(report).to include(
        warnings: [schema_warning],
        messages: [
          "Database migration(s) added. Remember to:\n" \
          "- Run migrations in development and test\n" \
          "- Update seeds if needed\n" \
          "- Consider backward compatibility"
        ]
      )
    end

    it "skips the schema warning with schema: false" do
      dangerfile.sof.check(schema: false)

      expect(report[:warnings]).to be_empty
    end

    context "when db/schema.rb changes too" do
      let(:modified) { %w[db/schema.rb] }

      it "does not warn" do
        dangerfile.sof.check

        expect(report[:warnings]).to be_empty
      end
    end

    context "when a migration is only edited" do
      let(:added) { [] }
      let(:modified) { %w[db/migrate/20261230000000_add_rank_to_users.rb] }

      it "reports nothing" do
        dangerfile.sof.check

        expect(report.values_at(:warnings, :messages)).to all(be_empty)
      end
    end
  end

  describe "debug information" do
    let(:modified) { %w[app/models/user.rb] }
    let(:output) { dangerfile.ui.out.string }

    before do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("CI").and_return(nil)
    end

    it "prints the changelog inputs when DEBUG_DANGER is set" do
      allow(ENV).to receive(:[]).with("DEBUG_DANGER").and_return("1")

      dangerfile.sof.check

      expect(output).to include(
        'Modified files: ["app/models/user.rb"]',
        "Skip checks?: false",
        "Changelog trailer exists?: true",
        "Changelog needed?: true"
      )
    end

    it "prints nothing outside CI without DEBUG_DANGER" do
      allow(ENV).to receive(:[]).with("DEBUG_DANGER").and_return(nil)

      dangerfile.sof.check

      expect(output).not_to include("Danger Debug Information")
    end
  end
end
