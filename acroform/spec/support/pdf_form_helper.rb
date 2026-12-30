# frozen_string_literal: true

require "stringio"

module PdfFormHelper
  def build_pdf_form(validate: true)
    doc = HexaPDF::Document.new
    page = doc.pages.add
    form = doc.acro_form(create: true)
    yield(form, page) if block_given?
    io = StringIO.new
    doc.write(io, validate: validate)
    io.rewind
    io
  end

  def blank_pdf
    doc = HexaPDF::Document.new
    doc.pages.add
    io = StringIO.new
    doc.write(io)
    io.rewind
    io
  end

  def sample_form_pdf
    build_pdf_form do |form, page|
      form.create_text_field("FullName").create_widget(page, Rect: [50, 700, 250, 720])

      notes = form.create_text_field("Notes")
      notes.create_widget(page, Rect: [50, 600, 250, 690])
      notes.flag(:multiline)

      form.create_check_box("Agree").create_widget(page, Rect: [50, 560, 70, 580])

      level = form.create_radio_button("Level")
      level.create_widget(page, value: :Low, Rect: [50, 520, 70, 540])
      level.create_widget(page, value: :High, Rect: [80, 520, 100, 540])

      form.create_combo_box("Country", option_items: ["US", "CA"])
        .create_widget(page, Rect: [50, 480, 200, 500])
    end
  end
end

RSpec.configure do |config|
  config.include PdfFormHelper
end
