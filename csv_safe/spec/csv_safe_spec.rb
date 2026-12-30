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

    it "leaves strings that do not open with a trigger untouched" do
      aggregate_failures do
        expect(described_class.sanitize("Quarterly report")).to eq("Quarterly report")
        expect(described_class.sanitize("a=b")).to eq("a=b")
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
    it "returns a sanitized copy and leaves the input unchanged" do
      values = ["=cmd", "safe", 5, nil]

      expect(described_class.row(values)).to eq(["'=cmd", "safe", 5, nil])
      expect(values).to eq(["=cmd", "safe", 5, nil])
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

    it "passes CSV options through" do
      expect(described_class.generate_line(["=cmd", "safe"], col_sep: ";"))
        .to eq("'=cmd;safe\n")
    end
  end
end
