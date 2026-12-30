# frozen_string_literal: true

module Acroform
  class Inspector
    Field = Data.define(
      :name, :type, :value, :options, :read_only, :required, :tooltip, :page, :position
    )

    def self.fields(source)
      new(source).fields
    end

    def initialize(source)
      @source = source
    end

    def fields
      return [] unless form

      form.each_field(terminal_only: true)
        .map { |field| [locate(field), field] }
        .sort_by { |(loc, _)| reading_order(loc) }
        .map { |(loc, field)| build_field(field, loc) }
    end

    private

    def reading_order(loc) = [loc[:page] || Float::INFINITY, -(loc[:cy] || 0), loc[:cx] || 0]

    def build_field(field, loc)
      tooltip = field[:TU].to_s.strip
      Field.new(
        name: field.full_field_name,
        type: field.concrete_field_type,
        value: field.field_value,
        options: options_for(field),
        read_only: field.flagged?(:read_only),
        required: field.flagged?(:required),
        tooltip: tooltip.empty? ? nil : tooltip,
        page: loc[:page],
        position: loc[:position]
      )
    end

    def locate(field)
      widget = field.each_widget.first
      rect = widget && widget[:Rect]
      page_ref = widget && page_for(widget)
      return {} unless rect && page_ref

      number, page = page_ref
      cx = (rect[0] + rect[2]) / 2.0
      cy = (rect[1] + rect[3]) / 2.0
      {page: number, cx: cx, cy: cy, position: position_for(page, cx, cy)}
    end

    def position_for(page, cx, cy)
      box = page.box
      return nil unless box&.width&.positive? && box.height.positive?

      vertical = vertical_band((cy - box.bottom) / box.height)
      "#{vertical}-#{horizontal_band((cx - box.left) / box.width)}"
    end

    def vertical_band(fraction)
      return "top" if fraction > 0.66
      return "middle" if fraction > 0.33

      "bottom"
    end

    def horizontal_band(fraction)
      return "left" if fraction < 0.33
      return "center" if fraction < 0.66

      "right"
    end

    def page_for(widget)
      @page_for ||= {}.tap do |map|
        document.pages.each_with_index do |page, index|
          Array(page[:Annots]).each { |annot| map[annot] = [index + 1, page] }
        end
      end
      @page_for[widget]
    end

    def document
      @document ||= Acroform.open_document(@source)
    end

    def form
      @form ||= document.acro_form
    end

    def options_for(field)
      case field.concrete_field_type
      when :check_box, :radio_button
        Array(field.allowed_values) - [:Off]
      when :combo_box, :list_box
        Array(field.option_items)
      end
    end
  end
end
