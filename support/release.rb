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

  # Tags the gem's releases <gem>-v<version> and builds its changelog from its own commits.
  # Call inside Reissue::Task.create, after bundler/gem_tasks is required.
  def self.release_as(gem_name, task)
    unless task.respond_to?(:tag_pattern=)
      raise "#{gem_name} needs reissue 0.4.10 or later to release from here"
    end

    Reissue::FragmentHandler::GitFragmentHandler.prepend(GemScopedTrailers)
    task.tag_pattern = /\A#{Regexp.escape(gem_name)}-v(\d+\.\d+\.\d+.*)\z/
    Bundler::GemHelper.tag_prefix = "#{gem_name}-"
  end
end
