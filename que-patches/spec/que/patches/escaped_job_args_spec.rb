# frozen_string_literal: true

require "tmpdir"
require "action_controller/railtie"
require "que/view"
require "que/patches/escaped_job_args"

Class.new(Rails::Application) do
  config.root = Dir.mktmpdir
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "0" * 64
end.initialize!

RSpec.describe Que::Patches::EscapedJobArgs do
  let(:view) { ActionView::Base.empty.extend(Que::View::ApplicationHelper) }
  let(:markup) { "<script>alert(1)</script>" }
  let(:escaped) { "&lt;script&gt;alert(1)&lt;/script&gt;" }
  let(:que_job) { {job_class: "ReportJob", args: [markup, 1], kwargs: {}} }

  it "is prepended to que-view's helper when the app prepares" do
    expect(Que::View::ApplicationHelper.ancestors.first).to eq(described_class)
  end

  it "escapes the args of a job enqueued through Que" do
    expect(view.humanized_job_args(que_job)).to eq("#{escaped}<br>1<br>{}")
  end

  it "escapes the args of a job enqueued through ActiveJob" do
    job = {
      job_class: "ActiveJob::QueueAdapters::QueAdapter::JobWrapper",
      args: [{job_class: "ReportJob", arguments: [markup, {_aj_symbol_keys: [], id: 1}]}]
    }

    expect(view.humanized_job_args(job)).to eq("#{escaped}<br>{id: 1}")
  end

  it "is still needed; drop it once que-view escapes job args itself" do
    original = Que::View::ApplicationHelper
      .instance_method(:humanized_job_args).super_method.bind(view)

    expect(original.call(que_job)).to include(markup)
  end
end
