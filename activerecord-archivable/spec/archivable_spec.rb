# frozen_string_literal: true

class TestChildItem < ActiveRecord::Base
  include Archivable

  belongs_to :test_archivable
end

class TestArchivable < ActiveRecord::Base
  include Archivable

  has_many :test_child_items, dependent: :destroy
  default_scope { live }
end

RSpec.describe Archivable do
  let(:model_class) { TestArchivable }
  let(:record) { model_class.create!(name: "Test Record") }

  describe "scopes" do
    let!(:live_item) { TestChildItem.create!(title: "Live") }
    let!(:archived_item) { TestChildItem.create!(title: "Archived", deleted_at: Time.current) }

    it ".live returns records without deleted_at" do
      expect(TestChildItem.live).to contain_exactly(live_item)
    end

    it ".archived returns records with deleted_at" do
      expect(TestChildItem.archived).to contain_exactly(archived_item)
    end
  end

  describe ".deleted" do
    let!(:archived) { model_class.create!(name: "Archived", deleted_at: Time.current) }

    before { record }

    it "returns archived records past the default scope" do
      expect(model_class.deleted).to contain_exactly(archived)
    end

    it "filters on deleted_at where a model redefines archived" do
      redefined = Class.new(model_class) { scope :archived, -> { none } }

      expect(redefined.deleted.map(&:id)).to eq([archived.id])
    end
  end

  describe ".dependent_destroy_associations" do
    it "returns associations with dependent: :destroy" do
      expect(model_class.dependent_destroy_associations.map(&:name)).to eq([:test_child_items])
    end

    it "excludes associations with another :dependent option" do
      nullifying = Class.new(model_class) do
        has_many :other_items, class_name: "TestChildItem", dependent: :nullify
      end

      expect(nullifying.dependent_destroy_associations.map(&:name)).to eq([:test_child_items])
    end
  end

  describe "#archived? and #soft_deleted?" do
    context "when deleted_at is nil" do
      it "returns false" do
        expect(record.archived?).to be false
        expect(record.soft_deleted?).to be false
      end
    end

    context "when deleted_at is set" do
      before { record.update!(deleted_at: Time.current) }

      it "returns true" do
        expect(record.archived?).to be true
        expect(record.soft_deleted?).to be true
      end
    end

    it "soft_deleted? is an alias for archived?" do
      expect(record.method(:soft_deleted?)).to eq(record.method(:archived?))
    end
  end

  describe "#being_soft_deleted?" do
    context "when deleted_at is not changing" do
      it "returns false for a live record" do
        expect(record.being_soft_deleted?).to be false
      end

      it "returns false for an already deleted record" do
        record.update!(deleted_at: Time.current)
        record.reload
        expect(record.being_soft_deleted?).to be false
      end
    end

    context "when deleted_at is being set" do
      it "returns true" do
        record.deleted_at = Time.current
        expect(record.being_soft_deleted?).to be true
      end
    end

    context "when deleted_at is being cleared" do
      it "returns false" do
        record.update!(deleted_at: Time.current)
        record.deleted_at = nil
        expect(record.being_soft_deleted?).to be false
      end
    end
  end

  describe "#newly_archived?" do
    it "returns true after the save that sets deleted_at" do
      record.update!(deleted_at: Time.current)
      expect(record.newly_archived?).to be true
    end

    it "returns false after a save that leaves deleted_at alone" do
      record.update!(deleted_at: Time.current)
      record.update!(name: "Renamed")
      expect(record.newly_archived?).to be false
    end

    it "returns false after the save that clears deleted_at" do
      record.update!(deleted_at: Time.current)
      record.update!(deleted_at: nil)
      expect(record.newly_archived?).to be false
    end

    it "returns true in an after_update callback where being_soft_deleted? reads false" do
      seen = {}
      watched = Class.new(model_class) do
        after_update { seen.update(newly: newly_archived?, being: being_soft_deleted?) }
      end

      watched.find(record.id).destroy

      expect(seen).to eq(newly: true, being: false)
    end
  end

  describe "#exterminate" do
    it "permanently deletes the record" do
      record_id = record.id
      record.exterminate
      expect(model_class.unscoped.find_by(id: record_id)).to be_nil
    end

    context "with dependent associations" do
      let!(:child1) { TestChildItem.create!(title: "Child 1", test_archivable: record) }
      let!(:child2) { TestChildItem.create!(title: "Child 2", test_archivable: record) }

      it "permanently deletes the dependents" do
        child1_id = child1.id
        child2_id = child2.id

        record.exterminate

        expect(TestChildItem.unscoped.find_by(id: child1_id)).to be_nil
        expect(TestChildItem.unscoped.find_by(id: child2_id)).to be_nil
      end

      it "calls exterminate on each dependent" do
        allow(record).to receive(:test_child_items).and_return([child1, child2])
        expect(child1).to receive(:exterminate)
        expect(child2).to receive(:exterminate)

        record.exterminate
      end

      it "reloads the record before final destroy" do
        expect(record).to receive(:reload).and_call_original
        record.exterminate
      end

      it "passes :force flag to destroy" do
        expect(record).to receive(:destroy).with(:force)
        record.exterminate
      end
    end
  end

  describe "#restore" do
    context "when record is archived" do
      before { record.destroy }

      it "brings the record back" do
        record.restore
        expect(model_class.find(record.id)).not_to be_archived
      end
    end

    context "when record is not archived" do
      it "does not call revive" do
        expect(record).not_to receive(:revive)
        record.restore
      end

      it "returns self" do
        expect(record.restore).to eq(record)
      end
    end
  end
end
