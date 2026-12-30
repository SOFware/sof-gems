# frozen_string_literal: true

RSpec.describe RuboCop::Cop::SOF::NoSleep, :config do
  let(:offense) { "Wait with Capybara's `have_*` or `have_no_*` matchers instead of sleeping." }

  it "flags a bare sleep, with or without parentheses" do
    expect_offense(<<~RUBY)
      sleep 1
      ^^^^^^^ #{offense}
      sleep(0.5)
      ^^^^^^^^^^ #{offense}
    RUBY
  end

  it "flags sleep sent to Kernel, so the receiver is no way around the cop" do
    expect_offense(<<~RUBY)
      Kernel.sleep 1
      ^^^^^^^^^^^^^^ #{offense}
      ::Kernel.sleep(0.5)
      ^^^^^^^^^^^^^^^^^^^ #{offense}
    RUBY
  end

  it "ignores a sleep method on any other receiver" do
    expect_no_offenses(<<~RUBY)
      worker.sleep 1
      Timecop.sleep
      expect(page).to have_text("Saved")
    RUBY
  end
end
