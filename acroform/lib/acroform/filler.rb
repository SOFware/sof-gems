# frozen_string_literal: true

require "stringio"

module Acroform
  class Filler
    class Error < StandardError; end

    TRANSFORMS = {
      "upcase" => ->(value, _arg) { value.to_s.upcase },
      "downcase" => ->(value, _arg) { value.to_s.downcase },
      "titleize" => ->(value, _arg) { value.to_s.split(/\s+/).map(&:capitalize).join(" ") },
      "date" => ->(value, arg) {
        value.respond_to?(:strftime) ? value.strftime(arg || "%Y-%m-%d") : value.to_s
      },
      "join" => ->(value, arg) { Array(value).join(arg || ", ") }
    }.freeze

    FIT_MIN_FONT = 4.0
    MAX_SHRINK_STEPS = 17
    DESCENDER_EM = 0.22
    private_constant :MAX_SHRINK_STEPS, :DESCENDER_EM

    def initialize(template, mapping)
      @template = template
      @mapping = mapping
    end

    def fill(data)
      @data = data || {}
      @text_fields = []
      @fit_fields = []

      wrap_appearance_streams_as_forms
      bindings.each { |field_name, config| apply_binding(field_name, normalize(config)) }
      repeats.each { |repeat| apply_repeat(normalize(repeat)) }

      left_justify_text_fields
      regenerate_text_appearances
      shrink_overflowing_multiline_fields
      form.flatten if flatten?
      render
    end

    private

    def apply_binding(field_name, config)
      field = form.field_by_name(field_name)
      return log_missing(field_name) unless field

      raw = config.key?(:const) ? config[:const] : fetch(@data, config[:data])
      raw = raw.is_a?(Hash) ? fetch(raw, config[:key]) : nil if config.key?(:key)
      assign(field, raw, config)
    end

    def apply_repeat(repeat)
      list = Array(fetch(@data, repeat[:list]))
      start = repeat[:start] || 1
      rows = repeat[:rows] || list.size

      rows.times do |index|
        row = list[index]
        next if row.nil?

        number = start + index
        repeat[:fields].each do |pattern, spec|
          spec = spec.is_a?(Hash) ? normalize(spec) : {item: spec}
          field_name = repeat_field_name(pattern, spec, number, index)
          next if field_name.nil?

          field = form.field_by_name(field_name)
          next log_missing(field_name) unless field

          assign(field, fetch(row, spec[:item]), spec)
        end
      end
    end

    def repeat_field_name(pattern, spec, number, index)
      return spec[:names][index] if spec[:names]

      format(pattern.to_s, number)
    end

    def assign(field, raw, config)
      case field.concrete_field_type
      when :check_box
        assign_checkbox(field, raw, config)
      when :radio_button
        assign_radio(field, raw, config)
      else
        field.flag(:multiline) if config[:multiline] && field.field_type == :Tx
        # Font size 0 means auto-size, here and in later manual edits.
        field.set_default_appearance_string(font_size: 0) if config[:fit]
        return if raw.nil?

        @fit_fields << field if config[:fit]
        field.field_value = transform(raw, config[:transform]).to_s
        @text_fields << field
      end
    end

    def assign_checkbox(field, raw, config)
      checked = config.key?(:on) ? values_equal?(raw, config[:on]) : truthy?(raw)
      on_state = (Array(field.allowed_values) - [:Off]).first
      field.field_value = checked ? on_state : :Off
    end

    def assign_radio(field, raw, config)
      return if raw.nil?

      export = config[:map] ? (config[:map][raw.to_s] || config[:map][raw]) : raw
      return if export.nil?

      export = export.to_sym
      if Array(field.allowed_values).include?(export)
        field.field_value = export
      else
        log("radio #{field.full_field_name}: '#{export}' not in #{field.allowed_values.inspect}")
      end
    end

    def transform(value, name)
      return value if name.nil?

      base, arg = name.to_s.split(":", 2)
      fn = TRANSFORMS[base]
      raise Error, "Unknown transform: #{name.inspect}" unless fn

      fn.call(value, arg)
    end

    def wrap_appearance_streams_as_forms
      form.each_field do |field|
        field.each_widget do |widget|
          normal = widget[:AP]&.[](:N)
          next unless normal.is_a?(HexaPDF::Stream) && !normal.is_a?(HexaPDF::Type::Form)

          widget[:AP][:N] = document.wrap(normal, type: :XObject, subtype: :Form)
        end
      end
    end

    def left_justify_text_fields
      form.each_field { |field| field[:Q] = 0 if field.field_type == :Tx }
    end

    def regenerate_text_appearances
      @text_fields.uniq.each do |field|
        field.create_appearances(force: true)
      rescue HexaPDF::Error => e
        log("appearance generation failed for #{field.full_field_name}: #{e.message}")
      end
    end

    def shrink_overflowing_multiline_fields
      @fit_fields.uniq.each do |field|
        next unless field.flagged?(:multiline)

        MAX_SHRINK_STEPS.times do
          overflow, size = multiline_overflow(field)
          break unless overflow && size && size > FIT_MIN_FONT

          field.set_default_appearance_string(font_size: [size - 1, FIT_MIN_FONT].max)
          field.create_appearances(force: true)
        end
      end
    end

    def multiline_overflow(field)
      ops = appearance_operators(field)
      clip_bottom = clip_bottom_of(ops)&.to_f
      first_baseline = operands_of(ops, :Td)&.at(1)&.to_f
      font_size = operands_of(ops, :Tf)&.at(1)&.to_f
      return [false, nil] unless clip_bottom && first_baseline && font_size

      leading = operands_of(ops, :TL)&.at(0)&.to_f || font_size * 1.16
      line_count = ops.count { |operator, _| operator == :"T*" } + 1
      last_baseline = first_baseline - leading * (line_count - 1)

      [last_baseline - font_size * DESCENDER_EM < clip_bottom, font_size]
    end

    def appearance_operators(field)
      stream = appearance_stream(field)
      return [] unless stream

      ops = []
      HexaPDF::Content::Parser.parse(stream) do |operator, operands|
        # The parser reuses and clears one operands array between operators.
        ops << [operator, operands.dup]
      end
      ops
    end

    def operands_of(ops, operator) = ops.find { |name, _| name == operator }&.last

    # The clip (W) applies to the last `re` before it; earlier ones draw background or border.
    def clip_bottom_of(ops)
      clip = ops.index { |operator, _| operator == :W }
      return unless clip

      ops[0...clip].reverse_each.find { |operator, _| operator == :re }&.last&.at(1)
    end

    def appearance_stream(field)
      normal = field.each_widget.first&.[](:AP)&.[](:N)
      normal.stream if normal.respond_to?(:stream)
    end

    def bindings = opt(:bindings) || {}

    def repeats = opt(:repeats) || []

    def flatten? = !!opt(:flatten)

    def opt(key) = @mapping[key] || @mapping[key.to_s]

    def normalize(hash) = hash.transform_keys(&:to_sym)

    def fetch(hash, key)
      return nil if hash.nil? || key.nil?
      return hash[key] if hash.key?(key)
      return hash[key.to_s] if hash.key?(key.to_s)

      hash[key.to_sym] if hash.key?(key.to_sym)
    end

    def values_equal?(a, b) = a.to_s == b.to_s

    def truthy?(value)
      return false if value.nil? || value == false
      return false if value.respond_to?(:empty?) && value.empty?

      !%w[false 0].include?(value.to_s.strip.downcase)
    end

    def log_missing(field_name)
      log("field not found in template, skipping: #{field_name.inspect}")
    end

    def log(message)
      Acroform.logger&.debug("[Acroform::Filler] #{message}")
    end

    def document
      @document ||= Acroform.open_document(@template)
    end

    def form
      @form ||= document.acro_form || raise(Error, "Template has no AcroForm (not a fillable PDF)")
    end

    def render
      io = StringIO.new
      document.write(io)
      io.string
    end
  end
end
