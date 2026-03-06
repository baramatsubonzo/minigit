require_relative "repository"
require_relative "object"
require_relative "index"
require_relative "refs"
require_relative "commit"

module MiniGit
  class CLI
    def run(argv)
      command = argv.shift
      case command
      when "init"    then cmd_init
      when "add"     then cmd_add(argv)
      when "commit"  then cmd_commit(argv)
      when "log"     then cmd_log
      when nil       then usage
      else
        warn "minigit: '#{command}' is not a minigit command."
        exit 1
      end
    end

    private

    def cmd_init
      repo = Repository.new(Dir.pwd)
      repo.init
    end

    def cmd_add(files)
      repo = require_repo
      if files.empty?
        warn "Nothing specified, nothing added."
        exit 1
      end

      store = ObjectStore.new(repo.objects_path)
      index = Index.new(repo.index_path)

      files.each do |file|
        abs = File.expand_path(file, Dir.pwd)
        unless File.exist?(abs)
          warn "fatal: pathspec '#{file}' did not match any files"
          exit 128
        end

        content  = File.binread(abs)
        sha1     = store.write_object("blob", content)
        rel_path = File.relative_path(file, repo.work_dir) rescue file
        index.add(file, sha1)
      end
    end

    def cmd_commit(argv)
      repo = require_repo

      message = nil
      i = 0
      while i < argv.length
        if argv[i] == "-m"
          if argv[i + 1].nil?
            warn "error: switch 'm' requires a value"
            exit 1
          end
          message = argv[i + 1]
          i += 2
        else
          i += 1
        end
      end

      if message.nil?
        warn "error: switch 'm' requires a value"
        exit 1
      end

      store     = ObjectStore.new(repo.objects_path)
      index     = Index.new(repo.index_path)
      refs      = Refs.new(repo)
      committer = Committer.new(repo, store, index, refs)
      committer.commit(message)
    end

    def cmd_log
      repo  = require_repo
      store = ObjectStore.new(repo.objects_path)
      refs  = Refs.new(repo)

      sha1 = refs.resolve_head
      branch = refs.current_branch || "HEAD"

      if sha1.nil?
        warn "fatal: your current branch '#{branch}' does not have any commits yet"
        exit 128
      end

      loop do
        obj    = store.read_object(sha1)
        parsed = store.parse_commit(obj[:content])

        puts "commit #{sha1}"
        puts "Author: #{parsed[:author]}"
        puts "Date:   #{format_date(parsed[:author])}"
        puts
        puts "    #{parsed[:message]}"
        puts

        break unless parsed[:parent]
        sha1 = parsed[:parent]
      end
    end

    def require_repo
      repo = Repository.find(Dir.pwd)
      unless repo
        warn "fatal: not a minigit repository"
        exit 128
      end
      repo
    end

    def format_date(author_line)
      return "" unless author_line
      # Format: "Name <email> <unix_timestamp> <tz_offset>"
      parts = author_line.split(" ")
      return "" if parts.length < 2

      tz_offset  = parts.last
      unix_stamp = parts[-2]
      begin
        t = Time.at(unix_stamp.to_i)
        t.strftime("%a %b %-d %H:%M:%S %Y") + " #{tz_offset}"
      rescue
        author_line
      end
    end

    def usage
      puts "usage: minigit <command> [<args>]"
      puts
      puts "Available commands:"
      puts "  init      Initialize a new repository"
      puts "  add       Add files to the staging area"
      puts "  commit    Record changes to the repository"
      puts "  log       Show commit logs"
    end
  end
end
