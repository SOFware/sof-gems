# frozen_string_literal: true

require "tempfile"

RSpec.describe Acroform::Inspector do
  describe ".fields" do
    subject(:fields) { described_class.fields(sample_form_pdf) }

    let(:by_name) { fields.to_h { |field| [field.name, field] } }

    it "returns a Field for each terminal field" do
      expect(fields.map(&:name))
        .to contain_exactly("FullName", "Notes", "Agree", "Level", "Country")
    end

    it "names a nested field by its full name and leaves out its parent" do
      io = build_pdf_form do |form, page|
        form.create_text_field("Address.City").create_widget(page, Rect: [50, 700, 250, 720])
      end

      expect(described_class.fields(io).map(&:name)).to eq(["Address.City"])
    end

    it "classifies field types via HexaPDF concrete types" do
      aggregate_failures do
        expect(by_name["FullName"].type).to eq(:single_line_text_field)
        expect(by_name["Notes"].type).to eq(:multiline_text_field)
        expect(by_name["Agree"].type).to eq(:check_box)
        expect(by_name["Level"].type).to eq(:radio_button)
        expect(by_name["Country"].type).to eq(:combo_box)
      end
    end

    it "reports selectable options for button/choice fields and nil otherwise" do
      aggregate_failures do
        expect(by_name["Agree"].options).to eq([:Yes])
        expect(by_name["Level"].options).to contain_exactly(:Low, :High)
        expect(by_name["Country"].options).to eq(["US", "CA"])
        expect(by_name["FullName"].options).to be_nil
      end
    end

    it "reads the current field value" do
      io = build_pdf_form do |form, page|
        field = form.create_text_field("Filled")
        field.create_widget(page, Rect: [50, 700, 250, 720])
        field.field_value = "preset"
      end

      expect(described_class.fields(io).first.value).to eq("preset")
    end

    it "exposes read_only and required flags" do
      io = build_pdf_form do |form, page|
        field = form.create_text_field("Locked")
        field.create_widget(page, Rect: [50, 700, 250, 720])
        field.flag(:read_only)
        field.flag(:required)
      end

      field = described_class.fields(io).first

      aggregate_failures do
        expect(field.read_only).to be(true)
        expect(field.required).to be(true)
      end
    end

    it "accepts a file path as well as an IO" do
      Tempfile.create(["form", ".pdf"]) do |file|
        file.binmode
        file.write(sample_form_pdf.string)
        file.flush

        expect(described_class.fields(file.path).map(&:name)).to include("FullName")
      end
    end

    it "returns an empty array for a PDF with no form" do
      expect(described_class.fields(blank_pdf)).to eq([])
    end

    it "exposes the tooltip (/TU) as the human-readable name, nil when absent" do
      io = build_pdf_form do |form, page|
        field = form.create_text_field("Cryptic1")
        field.create_widget(page, Rect: [50, 700, 250, 720])
        field[:TU] = "Full legal name"
      end

      aggregate_failures do
        expect(described_class.fields(io).first.tooltip).to eq("Full legal name")
        expect(by_name["FullName"].tooltip).to be_nil
      end
    end

    it "reports the 1-based page and a coarse reading-position for each field" do
      field = by_name["FullName"]

      aggregate_failures do
        expect(field.page).to eq(1)
        expect(field.position).to eq("top-left")
      end
    end

    it "orders fields top-to-bottom then left-to-right (reading order)" do
      io = build_pdf_form do |form, page|
        form.create_text_field("Bottom").create_widget(page, Rect: [50, 100, 200, 120])
        form.create_text_field("TopRight").create_widget(page, Rect: [300, 700, 450, 720])
        form.create_text_field("TopLeft").create_widget(page, Rect: [50, 700, 200, 720])
      end

      expect(described_class.fields(io).map(&:name)).to eq(%w[TopLeft TopRight Bottom])
    end
  end
end
