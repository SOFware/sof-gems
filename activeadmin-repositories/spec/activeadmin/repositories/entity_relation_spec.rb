# frozen_string_literal: true

RSpec.describe ActiveAdminRepositories::EntityRelation do
  subject(:entity_relation) { described_class.new(ArticleRecord.where(nil), mapper) }

  let(:mapper) { ->(record) { Article.new(id: record.id, title: record.title, status: nil) } }

  let!(:alpha) { ArticleRecord.create!(title: "Alpha") }
  let!(:beta) { ArticleRecord.create!(title: "Beta") }
  let!(:gamma) { ArticleRecord.create!(title: "Gamma") }

  describe "#each" do
    it "yields the mapper's entities, not records" do
      yielded = []
      entity_relation.each { |entity| yielded << entity }

      expect(yielded).to all(be_a(Article))
      expect(yielded.map(&:title)).to contain_exactly("Alpha", "Beta", "Gamma")
    end

    it "returns an Enumerator without a block" do
      expect(entity_relation.each).to be_a(Enumerator)
    end
  end

  describe "#to_a" do
    it "maps every record" do
      expect(entity_relation.to_a.map(&:title)).to contain_exactly("Alpha", "Beta", "Gamma")
    end

    it "is the implicit array conversion, so Array() and flatten see entities" do
      expect(Array(entity_relation)).to all(be_a(Article))
      expect([entity_relation].flatten).to all(be_a(Article))
    end
  end

  describe "#find" do
    it "maps a single id" do
      expect(entity_relation.find(beta.id))
        .to eq(Article.new(id: beta.id, title: "Beta", status: nil))
    end

    it "maps several ids" do
      expect(entity_relation.find([alpha.id, gamma.id]).map(&:title))
        .to contain_exactly("Alpha", "Gamma")
    end

    it "raises RecordNotFound for an unknown id" do
      expect { entity_relation.find(0) }.to raise_error(ActiveRecord::RecordNotFound)
    end

    it "searches the entities with a block" do
      expect(entity_relation.find { |entity| entity.title == "Beta" }.title).to eq("Beta")
    end
  end

  describe "#find_by" do
    it "maps a match" do
      expect(entity_relation.find_by(title: "Alpha")).to be_a(Article)
    end

    it "returns nil without one" do
      expect(entity_relation.find_by(title: "Missing")).to be_nil
    end
  end

  describe "#first, #last and #take" do
    let(:ordered) { entity_relation.order(:title) }

    it "map one record" do
      expect([ordered.first.title, ordered.last.title, ordered.take.title])
        .to eq(%w[Alpha Gamma Alpha])
    end

    it "map several records given a count" do
      expect([ordered.first(2), ordered.last(2), ordered.take(2)].map { |page| page.map(&:title) })
        .to eq([%w[Alpha Beta], %w[Beta Gamma], %w[Alpha Beta]])
    end

    it "return nil on an empty relation" do
      empty = entity_relation.where(title: "Missing")

      expect([empty.first, empty.last, empty.take]).to eq([nil, nil, nil])
    end
  end

  describe "chained queries" do
    it "wraps a relation-returning call" do
      filtered = entity_relation.where(title: "Beta")

      expect(filtered).to be_a(described_class)
      expect(filtered.to_a.map(&:title)).to eq(["Beta"])
    end

    it "keeps wrapping across a chain" do
      expect(entity_relation.where.not(title: "Beta").reorder(:title).map(&:title))
        .to eq(%w[Alpha Gamma])
    end

    it "returns anything else as is" do
      expect(entity_relation.ids).to contain_exactly(alpha.id, beta.id, gamma.id)
    end

    it "exposes the relation's model" do
      expect([entity_relation.klass, entity_relation.model_name])
        .to eq([ArticleRecord, ArticleRecord.model_name])
    end
  end

  describe "#count" do
    it "counts in SQL without calling the mapper" do
      unmappable = described_class.new(ArticleRecord.where(nil), ->(_) { raise "mapped" })

      expect(unmappable.count).to eq(3)
    end

    it "takes a column like ActiveRecord" do
      expect(entity_relation.count(:id)).to eq(3)
    end

    it "counts the entities a block selects" do
      expect(entity_relation.count { |entity| entity.title.start_with?("A", "B") }).to eq(2)
    end
  end

  describe "#sum, #minimum and #maximum" do
    it "calculate in SQL without calling the mapper" do
      unmappable = described_class.new(ArticleRecord.where(nil), ->(_) { raise "mapped" })

      expect([unmappable.sum(:id), unmappable.minimum(:title), unmappable.maximum(:title)])
        .to eq([alpha.id + beta.id + gamma.id, "Alpha", "Gamma"])
    end

    it "sums what a block maps from each entity" do
      expect(entity_relation.sum { |entity| entity.title.length }).to eq(14)
    end
  end

  describe "#pluck and #pick" do
    it "read columns in SQL without calling the mapper" do
      unmappable = described_class.new(ArticleRecord.order(:title), ->(_) { raise "mapped" })

      expect(unmappable.pluck(:title)).to eq(%w[Alpha Beta Gamma])
      expect(unmappable.pick(:title)).to eq("Alpha")
    end
  end

  describe "#select" do
    it "narrows columns given arguments" do
      narrowed = entity_relation.select(:id, :title).order(:title)

      expect(narrowed).to be_a(described_class)
      expect(narrowed.map(&:title)).to eq(%w[Alpha Beta Gamma])
    end

    it "filters entities given a block" do
      expect(entity_relation.select { |entity| entity.title.start_with?("A", "G") }.map(&:title))
        .to contain_exactly("Alpha", "Gamma")
    end
  end

  describe "Kaminari pagination" do
    let(:page) { entity_relation.order(:title).page(1).per(2) }

    it "wraps the page" do
      expect(page).to be_a(described_class)
      expect(page.map(&:title)).to eq(%w[Alpha Beta])
    end

    it "passes the page's metadata through" do
      expect([page.total_pages, page.current_page, page.total_count]).to eq([2, 1, 3])
    end
  end

  describe "#ransack" do
    let(:search) { entity_relation.ransack(title_eq: "Beta") }

    it "returns an EntitySearch whose result maps entities" do
      expect(search).to be_a(ActiveAdminRepositories::EntitySearch)
      expect(search.result).to be_a(described_class)
      expect(search.result.map(&:title)).to eq(["Beta"])
    end

    it "forwards the search's own methods" do
      expect(search.klass).to eq(ArticleRecord)
    end

    it "forwards the methods Ransack answers through method_missing" do
      expect(search.conditions).not_to be_empty
    end

    it "forwards a method the search does not report in respond_to?" do
      ransack_before_six = Class.new {
        def method_missing(*) = [:condition]
        def respond_to_missing?(*) = false
      }.new

      expect(ActiveAdminRepositories::EntitySearch.new(ransack_before_six, mapper).conditions)
        .to eq([:condition])
    end

    it "reads the search's instance variables" do
      expect(search.instance_variable_get(:@scope_args)).to eq({})
    end

    it "reads its own instance variables first" do
      expect(search.instance_variable_get(:@mapper)).to eq(mapper)
    end
  end
end
