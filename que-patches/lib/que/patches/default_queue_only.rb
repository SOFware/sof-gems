# frozen_string_literal: true

require "que"

module Que
  module Patches
    module DefaultQueueOnly
      def queue_as(*)
        raise ArgumentError, "#{name} calls queue_as, but Que workers only work the " \
          "#{Que::DEFAULT_QUEUE.inspect} queue unless started with --queue-name"
      end
    end
  end
end
