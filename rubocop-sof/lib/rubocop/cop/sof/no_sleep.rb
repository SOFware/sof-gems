# frozen_string_literal: true

module RuboCop
  module Cop
    module SOF
      # @example
      #   # bad
      #   sleep 1
      #   expect(page).to have_text("Saved")
      #
      #   # good
      #   expect(page).to have_text("Saved")
      class NoSleep < Base
        MSG = "Wait with Capybara's `have_*` or `have_no_*` matchers instead of sleeping."

        RESTRICT_ON_SEND = %i[sleep].freeze

        def_node_matcher :sleep_call?, <<~PATTERN
          (send {nil? (const {nil? cbase} :Kernel)} :sleep ...)
        PATTERN

        def on_send(node)
          add_offense(node) if sleep_call?(node)
        end
      end
    end
  end
end
