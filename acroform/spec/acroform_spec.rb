# frozen_string_literal: true

require "tempfile"

RSpec.describe Acroform do
  describe ".open_document" do
    it "opens a readable IO" do
      document = described_class.open_document(sample_form_pdf)

      expect(document.acro_form.field_by_name("FullName")).not_to be_nil
    end

    it "opens a file path" do
      Tempfile.create(["form", ".pdf"]) do |file|
        file.binmode
        file.write(sample_form_pdf.read)
        file.flush

        document = described_class.open_document(file.path)

        expect(document.acro_form.field_by_name("FullName")).not_to be_nil
      end
    end
  end
end
