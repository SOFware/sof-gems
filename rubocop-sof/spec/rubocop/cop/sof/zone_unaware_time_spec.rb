# frozen_string_literal: true

RSpec.describe RuboCop::Cop::SOF::ZoneUnawareTime, :config do
  it "flags each system clock read and names its zone-aware replacement" do
    expect_offense(<<~RUBY)
      Time.now
      ^^^^^^^^ Use `Time.current`; `Time.now` ignores the working zone.
      Date.today
      ^^^^^^^^^^ Use `Date.current`; `Date.today` ignores the working zone.
      DateTime.now
      ^^^^^^^^^^^^ Use `DateTime.current`; `DateTime.now` ignores the working zone.
    RUBY
  end

  it "flags a clock read that is converted afterwards, since the read itself ignores the zone" do
    expect_offense(<<~RUBY)
      Time.now.utc
      ^^^^^^^^ Use `Time.current`; `Time.now` ignores the working zone.
      ::Date.today.year
      ^^^^^^^^^^^^ Use `Date.current`; `Date.today` ignores the working zone.
    RUBY
  end

  it "flags a clock read given an offset, since it still ignores the working zone" do
    expect_offense(<<~RUBY)
      Time.now(in: "+05:00")
      ^^^^^^^^^^^^^^^^^^^^^^ Use `Time.current`; `Time.now` ignores the working zone.
    RUBY
  end

  it "flags parsing that reads a time outside the working zone" do
    expect_offense(<<~RUBY)
      Time.parse(value)
      ^^^^^^^^^^^^^^^^^ Use `Time.zone.parse`; `Time.parse` ignores the working zone.
      DateTime.parse(value)
      ^^^^^^^^^^^^^^^^^^^^^ Use `Time.zone.parse`, or `Date.parse` for date-only input; [...]
    RUBY
  end

  it "ignores zone-aware reads, date-only parsing and other methods on the same classes" do
    expect_no_offenses(<<~RUBY)
      Time.current
      Date.current
      Time.zone.now
      Time.zone.today
      Time.zone.parse(value)
      Date.parse(value)
      Date.new(2026, 10, 26)
      DateTime.current
    RUBY
  end

  it "ignores now, today and parse sent to anything else" do
    expect_no_offenses(<<~RUBY)
      clock.now
      Calendar.today
      JSON.parse(value)
    RUBY
  end
end
