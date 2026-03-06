require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "digest/sha1"
require "zlib"
require "json"

$LOAD_PATH.unshift(File.join(__dir__, "..", "lib"))
require "minigit/repository"
require "minigit/object"
require "minigit/index"

class TestAdd < Minitest::Test
  def setup
    @tmpdir = Dir.mktmpdir
    @repo   = MiniGit::Repository.new(@tmpdir)
    @repo.init
    @store  = MiniGit::ObjectStore.new(@repo.objects_path)
    @index  = MiniGit::Index.new(@repo.index_path)
  end

  def teardown
    FileUtils.rm_rf(@tmpdir)
  end

  def test_blob_object_saved_with_correct_sha1
    content = "hello world\n"
    header  = "blob #{content.bytesize}\0"
    expected_sha1 = Digest::SHA1.hexdigest(header + content)

    sha1 = @store.write_object("blob", content)
    assert_equal expected_sha1, sha1
  end

  def test_blob_object_file_exists
    content = "hello world\n"
    sha1    = @store.write_object("blob", content)

    path = File.join(@repo.objects_path, sha1[0, 2], sha1[2..])
    assert File.exist?(path)
  end

  def test_blob_object_is_zlib_compressed
    content = "hello\n"
    sha1    = @store.write_object("blob", content)
    path    = File.join(@repo.objects_path, sha1[0, 2], sha1[2..])

    raw = Zlib::Inflate.inflate(File.binread(path))
    assert raw.start_with?("blob #{content.bytesize}\0")
  end

  def test_index_entry_added
    content = "hello\n"
    sha1    = @store.write_object("blob", content)
    @index.add("hello.txt", sha1)

    index2 = MiniGit::Index.new(@repo.index_path)
    entry  = index2.entries.find { |e| e.path == "hello.txt" }
    refute_nil entry
    assert_equal sha1, entry.sha1
  end

  def test_index_entry_updated_on_re_add
    sha1a = @store.write_object("blob", "version1\n")
    sha1b = @store.write_object("blob", "version2\n")

    @index.add("file.txt", sha1a)
    @index.add("file.txt", sha1b)

    index2   = MiniGit::Index.new(@repo.index_path)
    entries  = index2.entries.select { |e| e.path == "file.txt" }
    assert_equal 1, entries.length
    assert_equal sha1b, entries.first.sha1
  end

  def test_index_has_mtime
    sha1 = @store.write_object("blob", "data\n")
    @index.add("file.txt", sha1)

    index2 = MiniGit::Index.new(@repo.index_path)
    entry  = index2.entries.first
    refute_nil entry.mtime
  end

  def test_read_object_roundtrip
    content = "roundtrip content\n"
    sha1    = @store.write_object("blob", content)
    obj     = @store.read_object(sha1)

    assert_equal "blob", obj[:type]
    assert_equal content.bytesize, obj[:size]
    assert_equal content, obj[:content]
  end
end
