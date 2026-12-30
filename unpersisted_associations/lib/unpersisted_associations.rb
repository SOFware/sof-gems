# frozen_string_literal: true

require_relative "unpersisted_associations/version"

module UnpersistedAssociations
  def has_one(name, ...)
    super
    reader = Module.new do
      define_method(name) do
        original = super()
        return original if original

        reflection = self.class.reflect_on_association(name)
        if (through = reflection.options[:through])
          send(through)&.send(reflection.options.fetch(:source) { reflection.name })
        else
          instance_variable_get(:"@#{reflection.options.fetch(:as) { reflection.name }}")
        end
      end
    end
    const_set(:"UnpersistedHasOne#{name.to_s.camelize}", reader)
    prepend reader
  end
end
