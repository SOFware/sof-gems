# frozen_string_literal: true

require "que/patches/keep_finished_jobs"

RSpec.describe Que::Patches::KeepFinishedJobs do
  before { allow(Que).to receive(:execute) }

  it "finishes a job that runs cleanly instead of destroying it" do
    Class.new(Que::Job) { def run = nil }.new(id: 1, args: [], kwargs: {})._run

    expect(Que).to have_received(:execute).with(:finish_job, [1])
    expect(Que).not_to have_received(:execute).with(:destroy_job, anything)
  end

  it "leaves a job that resolves itself alone" do
    Class.new(Que::Job) { def run = destroy }.new(id: 1, args: [], kwargs: {})._run

    expect(Que).to have_received(:execute).with(:destroy_job, [1]).once
    expect(Que).not_to have_received(:execute).with(:finish_job, anything)
  end
end
