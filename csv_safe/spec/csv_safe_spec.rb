# frozen_string_literal: true

RSpec.describe CsvSafe do
  describe ".sanitize" do
    it "prefixes a single quote onto cells that open with a formula trigger" do
      aggregate_failures do
        %w[= + - @].each do |trigger|
          expect(described_class.sanitize("#{trigger}cmd")).to eq("'#{trigger}cmd")
        end
        expect(described_class.sanitize("\tTabbed")).to eq("'\tTabbed")
        expect(described_class.sanitize("\rReturn")).to eq("'\rReturn")
      end
    end

    it "leaves ordinary strings untouched" do
      aggregate_failures do
        expect(described_class.sanitize("Vernon Gottlieb")).to eq("Vernon Gottlieb")
        expect(described_class.sanitize("a=b")).to eq("a=b") # trigger not at the start
        expect(described_class.sanitize("")).to eq("")
      end
    end

    it "passes non-string values straight through" do
      aggregate_failures do
        expect(described_class.sanitize(nil)).to be_nil
        expect(described_class.sanitize(5)).to eq(5)
        expect(described_class.sanitize(true)).to be(true)
      end
    end
  end

  describe ".row" do
    it "sanitizes every cell and returns a new array" do
      expect(described_class.row(["=cmd", "safe", 5, nil]))
        .to eq(["'=cmd", "safe", 5, nil])
    end
  end

  describe ".generate_line" do
    it "neutralizes a leading =/+/-/@ cell in the emitted CSV line" do
      expect(described_class.generate_line(["=cmd", "+1", "-2", "@x", "safe"]))
        .to eq("'=cmd,'+1,'-2,'@x,safe\n")
    end

    it "emits non-strings unchanged" do
      expect(described_class.generate_line([nil, 5])).to eq(",5\n")
    end
  end
end
