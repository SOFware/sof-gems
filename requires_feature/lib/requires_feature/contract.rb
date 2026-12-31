# frozen_string_literal: true

require "active_support/core_ext/class/subclasses"
require "requires_feature"

module RequiresFeature
  module Contract
    class << self
      def controllers(base, under:)
        root = File.join(File.expand_path(under), "")

        base.descendants.select do |controller|
          location = controller.name && Object.const_source_location(controller.name)
          location&.first&.start_with?(root)
        end
      end

      def problems(controllers, flags:)
        known = flags.map(&:to_s)

        controllers.flat_map do |controller|
          controller.feature_requirements.flat_map do |requirement|
            problems_for(controller, requirement, known)
          end
        end
      end

      private

      def problems_for(controller, requirement, known)
        flag = requirement.flag.inspect
        problems = []

        unless known.include?(requirement.flag.to_s)
          problems << "#{controller.name} requires #{flag}, which is not a known flag"
        end

        unless gate_filters(controller).include?(requirement.callback)
          problems << "#{controller.name} declares #{flag} " \
            "but its callback chain has no gate for it"
        end

        problems
      end

      def gate_filters(controller)
        controller._process_action_callbacks
          .select { |callback| callback.kind == :before }
          .map(&:filter)
      end
    end
  end
end
