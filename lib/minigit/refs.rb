require "fileutils"

module MiniGit
  class Refs
    def initialize(repo)
      @repo = repo
    end

    # Returns the current branch name (e.g., "main"), or nil if detached HEAD
    def current_branch
      head_content = File.read(@repo.head_path).chomp
      if head_content.start_with?("ref: refs/heads/")
        head_content.sub("ref: refs/heads/", "")
      end
    end

    # Returns the SHA-1 of the commit that HEAD points to, or nil
    def resolve_head
      head_content = File.read(@repo.head_path).chomp
      if head_content.start_with?("ref: ")
        ref = head_content.sub("ref: ", "")
        ref_path = File.join(@repo.minigit_dir, ref)
        return nil unless File.exist?(ref_path)
        File.read(ref_path).chomp
      else
        head_content
      end
    end

    # Updates the branch that HEAD currently points to
    def update_head(sha1)
      head_content = File.read(@repo.head_path).chomp
      if head_content.start_with?("ref: ")
        ref = head_content.sub("ref: ", "")
        ref_path = File.join(@repo.minigit_dir, ref)
        FileUtils.mkdir_p(File.dirname(ref_path))
        File.write(ref_path, "#{sha1}\n")
      else
        File.write(@repo.head_path, "#{sha1}\n")
      end
    end
  end
end
