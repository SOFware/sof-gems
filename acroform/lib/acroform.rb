# frozen_string_literal: true

require "hexapdf"
require_relative "acroform/version"
require_relative "acroform/inspector"

module Acroform
  def self.open_document(source)
    if source.respond_to?(:seek)
      HexaPDF::Document.new(io: source)
    else
      HexaPDF::Document.open(source)
    end
  end
end
