# frozen_string_literal: true

RSpec.describe ActiveAdminRepositories::Adapter do
  describe "identity" do
    it "names the repository after itself" do
      expect(ArticleRepository.model_name.name).to eq("ArticleRepository")
    end

    it "is its own base class" do
      expect(ArticleRepository.base_class).to eq(ArticleRepository)
    end

    it "takes the record's primary key" do
      expect(ArticleRepository.primary_key).to eq("id")
    end

    it "names its relations outside ActiveAdmin::, so the Pundit adapter namespaces them" do
      expect(ArticleRepository.all.class.name).not_to start_with("ActiveAdmin::")
    end
  end

  describe "introspection" do
    it "answers with the record class's enums, columns and associations" do
      expect(ArticleRepository.defined_enums).to eq(ArticleRecord.defined_enums)
      expect(ArticleRepository.columns_hash.keys).to eq(ArticleRecord.columns_hash.keys)
      expect(ArticleRepository.content_columns.map(&:name)).to include("title")
      expect(ArticleRepository.column_for_attribute(:title).type).to eq(:string)
      expect(ArticleRepository.reflect_on_all_associations).to eq([])
      expect(ArticleRepository.reflect_on_association(:author)).to be_nil
    end

    it "answers with the record class's attribute names and i18n scope" do
      expect(ArticleRepository.human_attribute_name(:internal_note)).to eq("Internal note")
      expect(ArticleRepository.i18n_scope).to eq(:activerecord)
    end

    it "answers class methods of the record class it does not define" do
      expect(ArticleRepository.column_names).to eq(ArticleRecord.column_names)
      expect(ArticleRepository.quoted_table_name).to eq(ArticleRecord.quoted_table_name)
    end

    it "does not answer what the record class does not" do
      expect(ArticleRepository).not_to respond_to(:to_ary)
      expect { ArticleRepository.total_pages }.to raise_error(NoMethodError)
    end

    it "keeps a private record class private" do
      expect(ArticleRepository.public_methods).not_to include(:record_class)
    end
  end

  describe ".ransackable_attributes" do
    it "lists the entity's attributes and the default columns the table has" do
      expect(ArticleRepository.ransackable_attributes)
        .to eq(%w[title status id created_at updated_at])
    end

    it "lists ransackable_columns in place of the default" do
      repository = Class.new(ArticleRepository) do
        def self.name = "NoteRepository"
        def self.ransackable_columns = %w[id internal_note missing]
      end

      expect(repository.ransackable_attributes).to eq(%w[title status id internal_note])
    end

    it "falls back to the record class's list when the repository names no attributes" do
      expect(TagRepository.ransackable_attributes).to eq(%w[label])
    end

    it "serializes the same list" do
      expect(ArticleRepository.ransackable_attributes_for_serialization)
        .to eq(ArticleRepository.ransackable_attributes)
    end

    it "takes associations and scopes from the record class" do
      expect([ArticleRepository.ransackable_associations, ArticleRepository.ransackable_scopes])
        .to eq([[], []])
    end
  end

  describe "queries" do
    let!(:draft) { ArticleRecord.create!(title: "Draft", status: :draft) }
    let!(:published) { ArticleRecord.create!(title: "Published", status: :published) }

    it ".all maps every row to an entity" do
      expect(ArticleRepository.all).to be_a(ActiveAdminRepositories::EntityRelation)
      expect(ArticleRepository.all.to_a).to contain_exactly(
        Article.new(id: draft.id, title: "Draft", status: "draft"),
        Article.new(id: published.id, title: "Published", status: "published")
      )
    end

    it ".where filters" do
      expect(ArticleRepository.where(status: :published).map(&:title)).to eq(["Published"])
    end

    it ".none is empty" do
      expect(ArticleRepository.none.to_a).to eq([])
    end

    it ".find maps the row" do
      expect(ArticleRepository.find(draft.id).title).to eq("Draft")
    end

    it ".find maps several ids" do
      expect(ArticleRepository.find([draft.id, published.id]).map(&:title))
        .to contain_exactly("Draft", "Published")
    end

    it ".find raises RecordNotFound for an unknown id" do
      expect { ArticleRepository.find(0) }.to raise_error(ActiveRecord::RecordNotFound)
    end

    it ".find_by maps a match and returns nil without one" do
      expect(ArticleRepository.find_by(title: "Published").status).to eq("published")
      expect(ArticleRepository.find_by(title: "Missing")).to be_nil
    end

    it "sorts, filters and pages the way ActiveAdmin's index calls it" do
      search = ArticleRepository.reorder("title DESC").ransack(title_cont: "d")
      page = search.result.page(1).per(1)

      expect(page.map(&:title)).to eq(["Published"])
      expect([page.total_count, page.total_pages]).to eq([2, 2])
      expect(search.conditions.map { |condition| condition.attributes.map(&:name) })
        .to eq([["title"]])
    end

    it "counts in SQL" do
      expect(ArticleRepository.count).to eq(2)
    end
  end

  describe "without a record class" do
    it "says which class must define one" do
      expect { UnboundRepository.all }.to raise_error(
        NotImplementedError, "UnboundRepository must define .record_class, the model it reads"
      )
    end

    it "does not claim the record class's methods" do
      expect(UnboundRepository).not_to respond_to(:where_values_hash)
      expect { UnboundRepository.reorder(:id) }.to raise_error(NoMethodError)
    end
  end
end
