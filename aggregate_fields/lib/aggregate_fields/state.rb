# frozen_string_literal: true

module AggregateFields
  module State
    def key_state
      self.class.fields.select(&:key?).to_h { [it.key_name, public_send(it.key_name).as_json] }
    end
  end
end
