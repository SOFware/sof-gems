# frozen_string_literal: true

require "rails/railtie"

module Que
  module Patches
    module EscapedJobArgs
      def humanized_job_args(job)
        args = case job[:job_class]
        when "ActiveJob::QueueAdapters::QueAdapter::JobWrapper" then active_job_args(job)
        else que_args(job)
        end

        safe_join(args, tag.br)
      end
    end

    class Railtie < ::Rails::Railtie
      config.to_prepare do
        if defined?(::Que::View::ApplicationHelper)
          ::Que::View::ApplicationHelper.prepend(EscapedJobArgs)
        end
      end
    end
  end
end
