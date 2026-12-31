# frozen_string_literal: true

require "date"

RSpec.describe Acroform::Filler do
  def read_form(bytes) = HexaPDF::Document.new(io: StringIO.new(bytes)).acro_form

  def fill_and_read(mapping, data, template: sample_form_pdf)
    read_form(described_class.new(template, mapping).fill(data))
  end

  def value_of(mapping, data, field, **opts)
    fill_and_read(mapping, data, **opts).field_by_name(field).field_value
  end

  describe "scalar text bindings" do
    it "fills a text field from a data key" do
      value = value_of({bindings: {"FullName" => {data: "name"}}}, {name: "Jane Doe"}, "FullName")
      expect(value).to eq("Jane Doe")
    end

    it "leaves a field blank when the data value is nil" do
      value = value_of({bindings: {"FullName" => {data: "name"}}}, {}, "FullName")
      expect(value).to be_nil
    end

    it "fills a literal const value" do
      mapping = {bindings: {"FullName" => {const: "Approved"}}}
      expect(value_of(mapping, {}, "FullName")).to eq("Approved")
    end

    it "preserves newlines in a multiline field" do
      value = value_of({bindings: {"Notes" => {data: "notes"}}}, {notes: "line1\nline2"}, "Notes")
      expect(value).to eq("line1\nline2")
    end

    it "tolerates string keys in the mapping and data" do
      mapping = {"bindings" => {"FullName" => {"data" => "name"}}}
      expect(value_of(mapping, {"name" => "Bob"}, "FullName")).to eq("Bob")
    end

    it "reads string-keyed data through a symbol data key" do
      mapping = {bindings: {"FullName" => {data: :name}}}
      expect(value_of(mapping, {"name" => "Bob"}, "FullName")).to eq("Bob")
    end
  end

  describe "nested map bindings" do
    it "reads a value out of a nested map via `key`" do
      mapping = {bindings: {"FullName" => {data: "contacts", key: "Billing"}}}
      value = value_of(mapping, {contacts: {"Billing" => "Accounts Payable"}}, "FullName")
      expect(value).to eq("Accounts Payable")
    end

    it "leaves the field blank when the key is absent from the map" do
      mapping = {bindings: {"FullName" => {data: "contacts", key: "Shipping"}}}
      value = value_of(mapping, {contacts: {"Billing" => "Accounts Payable"}}, "FullName")
      expect(value).to be_nil
    end

    it "leaves the field blank when the map itself is missing" do
      mapping = {bindings: {"FullName" => {data: "contacts", key: "Billing"}}}
      value = value_of(mapping, {}, "FullName")
      expect(value).to be_nil
    end
  end

  describe "transforms" do
    def transformed(transform, value)
      mapping = {bindings: {"FullName" => {data: "v", transform: transform}}}
      value_of(mapping, {v: value}, "FullName")
    end

    it "applies upcase" do
      expect(transformed("upcase", "jane")).to eq("JANE")
    end

    it "applies a parameterized date format" do
      expect(transformed("date:%Y", Date.new(2026, 6, 8))).to eq("2026")
    end

    it "applies join with an argument" do
      expect(transformed("join:/", %w[a b c])).to eq("a/b/c")
    end

    it "raises on an unknown transform" do
      mapping = {bindings: {"FullName" => {data: "name", transform: "bogus"}}}

      expect { described_class.new(sample_form_pdf, mapping).fill({name: "x"}) }
        .to raise_error(Acroform::Filler::Error, /Unknown transform/)
    end
  end

  describe "checkboxes" do
    it "checks when the value matches `on`" do
      value = value_of({bindings: {"Agree" => {data: "agree", on: "yes"}}}, {agree: "yes"}, "Agree")
      expect(value).to eq(:Yes)
    end

    it "leaves it off when the value does not match `on`" do
      # HexaPDF reports an unchecked (:Off) checkbox's value as nil.
      value = value_of({bindings: {"Agree" => {data: "agree", on: "yes"}}}, {agree: "no"}, "Agree")
      expect(value).to be_nil
    end

    it "checks on a truthy value when `on` is omitted" do
      expect(value_of({bindings: {"Agree" => {data: "a"}}}, {a: true}, "Agree")).to eq(:Yes)
      expect(value_of({bindings: {"Agree" => {data: "a"}}}, {a: false}, "Agree")).to be_nil
    end

    it "leaves it off for a \"false\" or \"0\" string when `on` is omitted" do
      expect(value_of({bindings: {"Agree" => {data: "a"}}}, {a: "false"}, "Agree")).to be_nil
      expect(value_of({bindings: {"Agree" => {data: "a"}}}, {a: "0"}, "Agree")).to be_nil
    end
  end

  describe "radio buttons" do
    it "sets the mapped export value" do
      mapping = {bindings: {"Level" => {data: "lvl", map: {"hi" => "High"}}}}
      expect(value_of(mapping, {lvl: "hi"}, "Level")).to eq(:High)
    end

    it "uses the value directly when it matches an export value" do
      value = value_of({bindings: {"Level" => {data: "lvl"}}}, {lvl: "Low"}, "Level")
      expect(value).to eq(:Low)
    end

    it "skips silently when the export value is not valid for the field" do
      mapping = {bindings: {"Level" => {data: "lvl", map: {"x" => "Nope"}}}}
      expect(value_of(mapping, {lvl: "x"}, "Level")).to be_nil
    end
  end

  describe "choice fields" do
    it "selects a combo box option" do
      value = value_of({bindings: {"Country" => {data: "country"}}}, {country: "CA"}, "Country")
      expect(value).to eq("CA")
    end

    it "ignores a multiline flag on a choice field instead of crashing" do
      mapping = {bindings: {"Country" => {data: "country", multiline: true}}}

      expect { fill_and_read(mapping, {country: "CA"}) }.not_to raise_error
      expect(value_of(mapping, {country: "CA"}, "Country")).to eq("CA")
    end
  end

  describe "missing fields" do
    it "skips fields named in the mapping but absent from the template" do
      mapping = {bindings: {"NotThere" => {data: "x"}, "FullName" => {data: "x"}}}
      expect(value_of(mapping, {x: "y"}, "FullName")).to eq("y")
    end

    it "raises when the template has no form at all" do
      expect { described_class.new(blank_pdf, {bindings: {"X" => {const: "y"}}}).fill({}) }
        .to raise_error(Acroform::Filler::Error, /no AcroForm/)
    end
  end

  describe "logging" do
    let(:logger) { double("logger", debug: nil) }

    before { Acroform.logger = logger }
    after { Acroform.logger = nil }

    it "logs a mapped field the template lacks" do
      described_class.new(sample_form_pdf, {bindings: {"NotThere" => {data: "x"}}}).fill({x: "y"})

      expect(logger).to have_received(:debug).with(/field not found.*"NotThere"/)
    end

    it "logs a radio value the field does not offer" do
      mapping = {bindings: {"Level" => {data: "lvl"}}}
      described_class.new(sample_form_pdf, mapping).fill({lvl: "Nope"})

      expect(logger).to have_received(:debug).with(/radio Level: 'Nope' not in/)
    end
  end

  describe "repeats" do
    def order_pdf
      build_pdf_form do |form, page|
        (1..3).each do |n|
          top = 740 - n * 30
          form.create_text_field("Qty_#{n}").create_widget(page, Rect: [50, top - 20, 150, top])
          form.create_text_field("Item_#{n}").create_widget(page, Rect: [160, top - 20, 350, top])
        end
      end
    end

    let(:mapping) do
      {
        repeats: [
          {list: "items", rows: 3,
           fields: {"Qty_%d" => {item: "qty"}, "Item_%d" => {item: "name"}}}
        ]
      }
    end

    it "spreads a list across indexed rows and leaves the rest blank" do
      data = {items: [{qty: "2", name: "Widget"}, {qty: "5", name: "Gadget"}]}
      form = fill_and_read(mapping, data, template: order_pdf)

      aggregate_failures do
        expect(form.field_by_name("Qty_1").field_value).to eq("2")
        expect(form.field_by_name("Item_1").field_value).to eq("Widget")
        expect(form.field_by_name("Qty_2").field_value).to eq("5")
        expect(form.field_by_name("Item_2").field_value).to eq("Gadget")
        expect(form.field_by_name("Qty_3").field_value).to be_nil
      end
    end

    it "numbers rows from `start`" do
      mapping = {repeats: [{list: "items", start: 2, fields: {"Item_%d" => "name"}}]}
      form = fill_and_read(mapping, {items: [{name: "Widget"}]}, template: order_pdf)

      aggregate_failures do
        expect(form.field_by_name("Item_1").field_value).to be_nil
        expect(form.field_by_name("Item_2").field_value).to eq("Widget")
      end
    end

    def irregular_rows_pdf
      build_pdf_form do |form, page|
        %w[Name Name_2 Name_3].each_with_index do |name, i|
          form.create_text_field(name)
            .create_widget(page, Rect: [50, 720 - i * 30, 350, 740 - i * 30])
        end
      end
    end

    it "fills each row's field by explicit name when they aren't consistently numbered" do
      mapping = {repeats: [{list: "items", rows: 3,
                            fields: {"name" => {item: "name", names: %w[Name Name_2 Name_3]}}}]}
      data = {items: [{name: "Widget"}, {name: "Gadget"}]}
      form = fill_and_read(mapping, data, template: irregular_rows_pdf)

      aggregate_failures do
        expect(form.field_by_name("Name").field_value).to eq("Widget")
        expect(form.field_by_name("Name_2").field_value).to eq("Gadget")
        expect(form.field_by_name("Name_3").field_value).to be_nil
      end
    end

    it "flags a repeat row field multiline when the spec asks for it" do
      mapping = {repeats: [{list: "items", rows: 3,
                            fields: {"Item_%d" => {item: "name", multiline: true}}}]}
      form = fill_and_read(mapping, {items: [{name: "Widget"}]}, template: order_pdf)

      expect(form.field_by_name("Item_1").flagged?(:multiline)).to be(true)
    end
  end

  describe "multiline" do
    def single_line_form
      build_pdf_form do |form, page|
        cell = form.create_text_field("Cell")
        cell.create_widget(page, Rect: [50, 700, 250, 724])
        cell.set_default_appearance_string(font_size: 12)
      end
    end

    def cell_after(binding, data)
      fill_and_read({bindings: {"Cell" => binding}}, data, template: single_line_form)
        .field_by_name("Cell")
    end

    it "flags the field multiline so long values wrap instead of overflowing one line" do
      field = cell_after({data: "v", multiline: true}, {v: "text"})
      expect(field.flagged?(:multiline)).to be(true)
    end

    it "leaves a field single-line when multiline is not set" do
      field = cell_after({data: "v"}, {v: "text"})
      expect(field.flagged?(:multiline)).to be(false)
    end

    it "still configures a blank field so a later manual entry wraps and auto-sizes" do
      field = cell_after({data: "v", multiline: true, fit: true}, {})

      aggregate_failures do
        expect(field.field_value).to be_nil
        expect(field.flagged?(:multiline)).to be(true)
        expect(field[:DA]).to match(/\b0 Tf\b/)
      end
    end
  end

  describe "appearance streams without /Type /Subtype" do
    def untyped_appearance_form
      build_pdf_form(validate: false) do |form, page|
        widget = form.create_text_field("Name").create_widget(page, Rect: [10, 10, 200, 40])
        widget[:AP] = {N: form.document.add({BBox: [0, 0, 190, 30]}, stream: "")}
      end
    end

    it "fills the field and renders the value into its appearance" do
      form = fill_and_read({bindings: {"Name" => {data: "v"}}}, {v: "hello"},
        template: untyped_appearance_form)
      field = form.field_by_name("Name")

      aggregate_failures do
        expect(field.field_value).to eq("hello")
        expect(field.each_widget.first[:AP][:N].stream).to include("(hello)")
      end
    end
  end

  describe "flatten" do
    it "removes the form when flatten is set" do
      mapping = {flatten: true, bindings: {"FullName" => {data: "name"}}}
      form = fill_and_read(mapping, {name: "Jane"})
      expect(form).to be_nil
    end

    it "keeps the form interactive when flatten is not set" do
      form = fill_and_read({bindings: {"FullName" => {data: "name"}}}, {name: "Jane"})
      expect(form).not_to be_nil
    end
  end

  describe "filling more than once" do
    let(:mapping) { {bindings: {"FullName" => {data: "name"}}} }

    it "starts each fill from the template, not from the previous fill" do
      filler = described_class.new(sample_form_pdf, mapping)
      filler.fill(name: "Jane Doe")

      expect(read_form(filler.fill({})).field_by_name("FullName").field_value).to be_nil
    end

    it "fills again after a flattening fill" do
      filler = described_class.new(sample_form_pdf, mapping.merge(flatten: true))
      filler.fill(name: "Jane Doe")
      document = HexaPDF::Document.new(io: StringIO.new(filler.fill(name: "John Roe")))

      expect(document.each.grep(HexaPDF::Stream).map(&:stream).join).to include("(John Roe)")
    end
  end

  describe "justification and auto-sizing" do
    def styled_form
      build_pdf_form do |form, page|
        centered = form.create_text_field("Centered")
        centered.create_widget(page, Rect: [50, 700, 250, 720])
        centered[:Q] = 1
        centered.field_value = "seed"
        centered.create_appearances

        fixed = form.create_text_field("Fixed")
        fixed.create_widget(page, Rect: [50, 600, 250, 620])
        fixed.set_default_appearance_string(font: "Helvetica", font_size: 24)
      end
    end

    def styled_after(binding)
      fill_and_read({bindings: binding}, {v: "long value"}, template: styled_form)
    end

    def appearance_text_x(form, field)
      stream = form.field_by_name(field).each_widget.first[:AP][:N].stream
      stream[/([\d.]+) [\d.]+ Td/, 1].to_f
    end

    it "forces every text field to left justification" do
      form = styled_after("Centered" => {data: "v"})
      expect(form.field_by_name("Centered")[:Q]).to eq(0)
    end

    it "rebuilds the appearance so the rendered text actually sits at the left edge" do
      form = styled_after("Centered" => {data: "v"})
      expect(appearance_text_x(form, "Centered")).to be < 10
    end

    it "auto-sizes the font when fit is set" do
      form = styled_after("Fixed" => {data: "v", fit: true})
      expect(form.field_by_name("Fixed")[:DA]).to match(/\b0 Tf\b/)
    end

    it "leaves the font size alone when fit is not set" do
      form = styled_after("Fixed" => {data: "v"})
      expect(form.field_by_name("Fixed")[:DA]).to match(/\b24 Tf\b/)
    end
  end

  describe "multiline auto-fit" do
    def multiline_form(bordered: false)
      build_pdf_form do |form, page|
        field = form.create_text_field("Summary")
        field.flag(:multiline)
        widget = field.create_widget(page, Rect: [50, 650, 331, 693.7])
        next unless bordered

        widget.background_color(0.9)
        widget.border_style(color: 0, width: 2)
      end
    end

    def fit(text, bordered: false)
      fill_and_read({bindings: {"Summary" => {data: "v", fit: true}}}, {v: text},
        template: multiline_form(bordered: bordered))
    end

    let(:long_text) do
      "Replace the worn intake gasket on the north pump, flush the coolant lines, " \
        "recalibrate the pressure sensors against the reference gauge, and record every " \
        "reading in the maintenance log before the unit goes back into service next week."
    end

    def last_line_and_clip(form, field)
      stream = form.field_by_name(field).each_widget.first[:AP][:N].stream
      clip_bottom = stream[/-?[\d.]+ (-?[\d.]+) -?[\d.]+ -?[\d.]+ re/, 1].to_f
      first = stream[/BT\s+-?[\d.]+ (-?[\d.]+) Td/, 1].to_f
      leading = stream[/([\d.]+) TL/, 1].to_f
      # Strip the drawn strings so their text can't pass for T* operators.
      lines = stream.gsub(/\((?:\\.|[^\\)])*\)/m, "").scan("T*").size + 1
      [first - leading * (lines - 1), clip_bottom]
    end

    # 0 means auto-size, i.e. never shrunk.
    def da_font_size(form, field)
      form.field_by_name(field)[:DA][%r{/\w+ ([\d.]+) Tf}, 1].to_f
    end

    it "shrinks a multiline fit field until its last line clears the box" do
      last_baseline, clip_bottom = last_line_and_clip(fit(long_text), "Summary")

      expect(last_baseline).to be > clip_bottom
    end

    it "measures the overflow against the clip box, not the widget's background" do
      expect(da_font_size(fit(long_text, bordered: true), "Summary")).to be > 0
    end

    it "leaves a short multiline fit field at the auto-size default" do
      expect(da_font_size(fit("Short note."), "Summary")).to eq(0)
    end

    it "does not shrink a fitting field whose text contains the T* line-break operator" do
      expect(da_font_size(fit("Mark T*1 and T*2."), "Summary")).to eq(0)
    end
  end
end
