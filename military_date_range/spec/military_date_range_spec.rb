# frozen_string_literal: true

RSpec.describe MilitaryDateRange do
  def render(start_value, end_value)
    described_class.new(start_value, end_value).result
  end

  context "with dates" do
    let(:today) { Date.new(2013, 9, 24) }

    it "returns a single date for a one-day range" do
      expect(render(today, today)).to eq "24 Sep 2013"
    end

    it "shares the month and year within one month" do
      expect(render(today, today + 1)).to eq "24-25 Sep 2013"
    end

    it "shares the year across months" do
      expect(render(today, today >> 1)).to eq "24 Sep - 24 Oct 2013"
    end

    it "repeats the year across years, even in the same month" do
      expect(render(today, today >> 12)).to eq "24 Sep 2013 - 24 Sep 2014"
    end

    it "parses date strings" do
      expect(render("2013-09-24", "2013-09-25")).to eq "24-25 Sep 2013"
    end

    it "pads days 1-9 with a leading space, except within one month" do
      fourth = Date.new(2013, 9, 4)

      aggregate_failures do
        expect(render(fourth, fourth)).to eq " 4 Sep 2013"
        expect(render(fourth, fourth >> 1)).to eq " 4 Sep -  4 Oct 2013"
        expect(render(fourth, fourth + 1)).to eq "4-5 Sep 2013"
      end
    end
  end

  context "with times" do
    let(:morning) { Time.new(2013, 9, 24, 9, 0) }
    let(:evening) { Time.new(2013, 9, 24, 17, 0) }
    let(:next_day_evening) { Time.new(2013, 9, 25, 17, 0) }
    let(:next_year_morning) { Time.new(2014, 9, 24, 9, 0) }

    it "returns a single datetime when start and end are equal" do
      expect(render(morning, morning)).to eq "24 Sep 2013 0900"
    end

    it "returns a time range for two times on the same day" do
      expect(render(morning, evening)).to eq "24 Sep 2013, 0900 - 1700"
    end

    it "returns per-endpoint times across days in the same year" do
      expect(render(morning, next_day_evening)).to eq "24 Sep 0900 - 25 Sep 2013 1700"
    end

    it "returns per-endpoint times across years" do
      expect(render(morning, next_year_morning)).to eq "24 Sep 2013 0900 - 24 Sep 2014 0900"
    end

    it "treats DateTime as a time" do
      expect(render(DateTime.new(2013, 9, 24, 9, 0), DateTime.new(2013, 9, 24, 17, 0)))
        .to eq "24 Sep 2013, 0900 - 1700"
    end
  end

  context "with invalid ranges" do
    let(:today) { Date.new(2013, 9, 24) }
    let(:morning) { Time.new(2013, 9, 24, 9, 0) }

    it "raises when start is nil" do
      expect { described_class.new(nil, today) }.to raise_error(ArgumentError, /required/)
    end

    it "raises when end is nil" do
      expect { described_class.new(today, nil) }.to raise_error(ArgumentError, /required/)
    end

    it "raises when a date is mixed with a time, in either order" do
      aggregate_failures do
        expect { described_class.new(today, morning) }.to raise_error(ArgumentError, /mixed/)
        expect { described_class.new(morning, today) }.to raise_error(ArgumentError, /mixed/)
      end
    end
  end
end
