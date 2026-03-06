require "json"
require "time"

module MiniGit
  class Index
    Entry = Struct.new(:path, :sha1, :mtime, keyword_init: true)

    def initialize(index_path)
      @index_path = index_path
      @entries    = {}
      load
    end

    def add(path, sha1)
      @entries[path] = Entry.new(
        path:  path,
        sha1:  sha1,
        mtime: Time.now.iso8601
      )
      save
    end

    def entries
      @entries.values
    end

    def empty?
      @entries.empty?
    end

    private

    def load
      return unless File.exist?(@index_path) && !File.zero?(@index_path)

      data = JSON.parse(File.read(@index_path), symbolize_names: true)
      (data[:entries] || []).each do |e|
        @entries[e[:path]] = Entry.new(path: e[:path], sha1: e[:sha1], mtime: e[:mtime])
      end
    rescue JSON::ParserError
      @entries = {}
    end

    def save
      data = {
        entries: @entries.values.map { |e| { path: e.path, sha1: e.sha1, mtime: e.mtime } }
      }
      File.write(@index_path, JSON.pretty_generate(data))
    end
  end
end
