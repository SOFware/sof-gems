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
end
