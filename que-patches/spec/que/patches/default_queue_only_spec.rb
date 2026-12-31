# frozen_string_literal: true

require "active_job"

RSpec.describe Que::Patches::DefaultQueueOnly do
  let(:application_job) { Class.new(ActiveJob::Base) { extend Que::Patches::DefaultQueueOnly } }

  it "raises when a job that inherits it names a queue" do
    stub_const("ReportJob", Class.new(application_job))

    expect { ReportJob.queue_as :reports }
      .to raise_error(ArgumentError, /ReportJob calls queue_as.*"default" queue/)
  end

  it "leaves queue_as alone in jobs that don't extend it" do
    job = Class.new(ActiveJob::Base) { queue_as :reports }

    expect(job.queue_name).to eq("reports")
  end
end
