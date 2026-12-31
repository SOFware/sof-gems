# frozen_string_literal: true

require_relative "patches/version"
require_relative "patches/json_deserialization"
require_relative "patches/default_queue_only"
require_relative "patches/escaped_job_args" if defined?(::Rails::Railtie)
