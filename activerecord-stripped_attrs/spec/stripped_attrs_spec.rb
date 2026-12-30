# frozen_string_literal: true

RSpec.describe StrippedAttrs do
  it "strips surrounding whitespace from each named attribute" do
    note = Note.new(title: "  Groceries \n", body: "\tmilk ")

    expect(note).to have_attributes(title: "Groceries", body: "milk")
  end

  it "strips on every assignment, including update" do
    note = Note.create!(title: "first")
    note.update!(title: " second ")

    expect(note.reload.title).to eq "second"
  end

  it "leaves attributes it wasn't given alone" do
    expect(Note.new(tag: " x ").tag).to eq " x "
  end

  it "passes nil and non-strings to the attribute's own setter" do
    note = Note.new(title: nil, rank: 3)

    expect(note).to have_attributes(title: nil, rank: 3)
  end

  it "collects every call's setters in one AttributeStripper module" do
    expect(Note::AttributeStripper.instance_methods).to contain_exactly(:title=, :body=, :rank=)
    expect(Note.ancestors).to include(Note::AttributeStripper)
  end

  it "runs beneath a setter the model defines, which calls super to reach it" do
    expect(Memo.new(tag: " X ").tag).to eq "x"
  end

  it "gives a subclass its own module and keeps its parent's" do
    expect(Memo::AttributeStripper).not_to equal(Note::AttributeStripper)
    expect(Memo.new(title: " t ").title).to eq "t"
  end

  it "refuses an abstract class, whose subclasses would lose the setter" do
    expect {
      Class.new(ActiveRecord::Base) do
        self.abstract_class = true
        stripped_attrs :title
      end
    }.to raise_error(ArgumentError, /abstract/)
  end

  describe Note do
    it_behaves_like "stripped attrs include", %i[title body]
  end
end
