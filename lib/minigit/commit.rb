require "time"

module MiniGit
  class Committer
    def initialize(repo, object_store, index, refs)
      @repo         = repo
      @object_store = object_store
      @index        = index
      @refs         = refs
    end

    def commit(message)
      if @index.empty?
        puts "nothing to commit"
        return
      end

      tree_sha1   = write_tree
      commit_sha1 = write_commit(tree_sha1, message)

      @refs.update_head(commit_sha1)

      branch = @refs.current_branch || "HEAD"
      puts "[#{branch} #{commit_sha1[0, 7]}] #{message}"

      commit_sha1
    end

    private

    def write_tree
      content = @object_store.build_tree_content(@index.entries)
      @object_store.write_object("tree", content)
    end

    def write_commit(tree_sha1, message)
      name      = ENV["MINIGIT_AUTHOR_NAME"]  || "Default User"
      email     = ENV["MINIGIT_AUTHOR_EMAIL"] || "user@example.com"
      timestamp = Time.now.strftime("%s %z")
      author    = "#{name} <#{email}> #{timestamp}"

      parent_sha1 = @refs.resolve_head

      lines = []
      lines << "tree #{tree_sha1}"
      lines << "parent #{parent_sha1}" if parent_sha1
      lines << "author #{author}"
      lines << "committer #{author}"
      lines << ""
      lines << message

      content = lines.join("\n")
      @object_store.write_object("commit", content)
    end
  end
end
