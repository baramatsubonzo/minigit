require "fileutils"

module MiniGit
  class Repository
    MINIGIT_DIR = ".minigit"

    attr_reader :work_dir, :minigit_dir, :objects_path, :refs_path, :heads_path,
                :head_path, :index_path

    def self.find(start_dir = Dir.pwd)
      dir = File.expand_path(start_dir)
      loop do
        candidate = File.join(dir, MINIGIT_DIR)
        return new(dir) if File.directory?(candidate)
        parent = File.dirname(dir)
        break if parent == dir
        dir = parent
      end
      nil
    end

    def initialize(work_dir)
      @work_dir    = work_dir
      @minigit_dir = File.join(work_dir, MINIGIT_DIR)
      @objects_path = File.join(@minigit_dir, "objects")
      @refs_path    = File.join(@minigit_dir, "refs")
      @heads_path   = File.join(@minigit_dir, "refs", "heads")
      @head_path    = File.join(@minigit_dir, "HEAD")
      @index_path   = File.join(@minigit_dir, "index")
    end

    def init
      if File.directory?(@minigit_dir)
        warn "warning: reinitialized existing MiniGit repository in #{@minigit_dir}"
        return
      end

      FileUtils.mkdir_p(@objects_path)
      FileUtils.mkdir_p(@heads_path)
      File.write(@head_path, "ref: refs/heads/main\n")
      File.write(@index_path, "")

      puts "Initialized empty MiniGit repository in #{@minigit_dir}"
    end

    def initialized?
      File.directory?(@minigit_dir)
    end
  end
end
