# frozen_string_literal: true

require "que"

module Que
  module Patches
    module KeepFinishedJobs
      private

      def default_resolve_action
        return unless que_target

        finish
      end
    end
  end
end

Que::JobMethods.prepend(Que::Patches::KeepFinishedJobs)
