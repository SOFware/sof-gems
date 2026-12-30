# frozen_string_literal: true

require "reissue/fragment_handler/git_fragment_handler"

module Monorepo
  # Reads changelog trailers only from commits that touch the gem's directory.
  module GemScopedTrailers
    private

    def commits_since_last_tag
      last_tag = find_last_tag
      range = last_tag ? "#{last_tag}..HEAD" : "HEAD"
      output = `git log #{range} --reverse --format=%h%x00%B%x00 -- . 2>/dev/null`

      output.split("\x00").each_slice(2).filter_map do |sha, message|
        sha = sha.to_s.strip
        {sha:, message: message.to_s} unless sha.empty?
      end
    end
  end

  # Tags the gem's releases <gem>-v<version>, names its release branches after it, and builds
  # its changelog from its own commits.
  # Call inside Reissue::Task.create, after bundler/gem_tasks is required.
  def self.release_as(gem_name, task)
    unless task.respond_to?(:tag_pattern=)
      raise "#{gem_name} needs reissue 0.4.10 or later to release from here"
    end

    Reissue::FragmentHandler::GitFragmentHandler.prepend(GemScopedTrailers)
    task.tag_pattern = /\A#{Regexp.escape(gem_name)}-v(\d+\.\d+\.\d+.*)\z/
    Bundler::GemHelper.tag_prefix = "#{gem_name}-"
    task.define_singleton_method(:define) do
      super()
      Monorepo.scope_branches(gem_name, tasker["#{name}:branch"])
    end
  end

  # finalize/1.2.0 becomes finalize/<gem>-v1.2.0, and reissue/next becomes reissue/<gem>-next.
  def self.scope_branches(gem_name, branch_task)
    actions = branch_task.actions.dup
    branch_task.clear_actions
    branch_task.enhance do |task, args|
      kind, rest = args[:branch_name].split("/", 2)
      rest = "v#{rest}" if rest&.match?(/\A\d/)
      scoped = Rake::TaskArguments.new([:branch_name], ["#{kind}/#{gem_name}-#{rest}"])
      actions.each { |action| action.call(task, scoped) }
    end
  end
end
