require "digest/sha1"
require "zlib"
require "fileutils"

module MiniGit
  class ObjectStore
    def initialize(objects_path)
      @objects_path = objects_path
    end

    def write_object(type, content)
      header = "#{type} #{content.bytesize}\0"
      store  = header + content
      sha1   = Digest::SHA1.hexdigest(store)

      dir  = File.join(@objects_path, sha1[0, 2])
      path = File.join(dir, sha1[2..])

      unless File.exist?(path)
        FileUtils.mkdir_p(dir)
        File.open(path, "wb") { |f| f.write(Zlib::Deflate.deflate(store)) }
      end

      sha1
    end

    def read_object(sha1)
      path = File.join(@objects_path, sha1[0, 2], sha1[2..])
      raise "Object not found: #{sha1}" unless File.exist?(path)

      raw    = Zlib::Inflate.inflate(File.binread(path))
      header, content = raw.split("\0", 2)
      type, size = header.split(" ")

      { type: type, size: size.to_i, content: content }
    end

    # Build a tree object content from index entries
    # Each entry: "100644 <filename>\0<20-byte binary SHA1>"
    def build_tree_content(entries)
      entries.map do |entry|
        sha1_binary = [entry[:sha1]].pack("H*")
        "100644 #{File.basename(entry[:path])}\0#{sha1_binary}"
      end.join
    end

    # Parse a commit object content into a hash
    def parse_commit(content)
      result = {}
      lines  = content.lines
      blank  = lines.index { |l| l.chomp.empty? }

      header_lines = blank ? lines[0...blank] : lines
      result[:message] = blank ? lines[(blank + 1)..].join.strip : ""

      header_lines.each do |line|
        key, value = line.chomp.split(" ", 2)
        result[key.to_sym] = value
      end

      result
    end
  end
end
