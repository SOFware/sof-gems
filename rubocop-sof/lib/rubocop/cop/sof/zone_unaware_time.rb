# frozen_string_literal: true

module RuboCop
  module Cop
    module SOF
      # @example
      #   # bad
      #   Time.now
      #   Date.today
      #   DateTime.now
      #   Time.parse(value)
      #   DateTime.parse(value)
      #
      #   # good
      #   Time.current
      #   Date.current
      #   DateTime.current
      #   Time.zone.parse(value)
      #   Date.parse(value)
      class ZoneUnawareTime < Base
        MSG = "Use `%<good>s`%<note>s; `%<bad>s` ignores the working zone."

        REPLACEMENTS = {
          [:Time, :now] => "Time.current",
          [:Date, :today] => "Date.current",
          [:DateTime, :now] => "DateTime.current",
          [:Time, :parse] => "Time.zone.parse",
          [:DateTime, :parse] => "Time.zone.parse"
        }.freeze

        NOTES = {
          [:DateTime, :parse] => ", or `Date.parse` for date-only input"
        }.freeze

        RESTRICT_ON_SEND = REPLACEMENTS.keys.map(&:last).uniq.freeze

        def_node_matcher :class_call, <<~PATTERN
          (send (const {nil? cbase} ${:Time :Date :DateTime}) $_ ...)
        PATTERN

        def on_send(node)
          class_call(node) do |klass, method|
            good = REPLACEMENTS[[klass, method]]
            next unless good

            note = NOTES.fetch([klass, method], "")
            message = format(MSG, good: good, note: note, bad: "#{klass}.#{method}")
            add_offense(node, message: message)
          end
        end
      end
    end
  end
end
