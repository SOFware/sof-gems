# frozen_string_literal: true

require "hexapdf"
require_relative "acroform/version"
require_relative "acroform/inspector"
require_relative "acroform/filler"

module Acroform
  class << self
    attr_accessor :logger
  end

  def self.open_document(source)
    if source.respond_to?(:seek)
      HexaPDF::Document.new(io: source)
    else
      HexaPDF::Document.open(source)
    end
  end
end
