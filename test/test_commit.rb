require "minitest/autorun"
require "tmpdir"
require "fileutils"

$LOAD_PATH.unshift(File.join(__dir__, "..", "lib"))
require "minigit/repository"
require "minigit/object"
require "minigit/index"
require "minigit/refs"
require "minigit/commit"

class TestCommit < Minitest::Test
  def setup
    @tmpdir = Dir.mktmpdir
    @repo   = MiniGit::Repository.new(@tmpdir)
    @repo.init
    @store  = MiniGit::ObjectStore.new(@repo.objects_path)
    @index  = MiniGit::Index.new(@repo.index_path)
    @refs   = MiniGit::Refs.new(@repo)
  end

  def teardown
    FileUtils.rm_rf(@tmpdir)
  end

  def add_file(path, content)
    sha1 = @store.write_object("blob", content)
    @index.add(path, sha1)
    sha1
  end

  def test_commit_generates_tree_and_commit_objects
    add_file("hello.txt", "hello\n")

    committer = MiniGit::Committer.new(@repo, @store, @index, @refs)
    commit_sha1 = nil
    capture_io { commit_sha1 = committer.commit("Initial commit") }

    obj = @store.read_object(commit_sha1)
    assert_equal "commit", obj[:type]
    assert_match(/^tree /, obj[:content])
  end

  def test_commit_updates_branch_ref
    add_file("hello.txt", "hello\n")

    committer = MiniGit::Committer.new(@repo, @store, @index, @refs)
    commit_sha1 = nil
    capture_io { commit_sha1 = committer.commit("Initial commit") }

    head_sha1 = @refs.resolve_head
    assert_equal commit_sha1, head_sha1
  end

  def test_second_commit_includes_parent
    add_file("hello.txt", "hello\n")
    committer = MiniGit::Committer.new(@repo, @store, @index, @refs)
    first_sha1 = nil
    capture_io { first_sha1 = committer.commit("First commit") }

    # reload index and add a new file
    @index2 = MiniGit::Index.new(@repo.index_path)
    sha1b   = @store.write_object("blob", "world\n")
    @index2.add("world.txt", sha1b)

    committer2 = MiniGit::Committer.new(@repo, @store, @index2, @refs)
    second_sha1 = nil
    capture_io { second_sha1 = committer2.commit("Second commit") }

    obj    = @store.read_object(second_sha1)
    parsed = @store.parse_commit(obj[:content])
    assert_equal first_sha1, parsed[:parent]
  end

  def test_empty_index_prints_nothing_to_commit
    committer = MiniGit::Committer.new(@repo, @store, @index, @refs)
    out, = capture_io { committer.commit("Should not commit") }
    assert_match(/nothing to commit/, out)
  end

  def test_commit_output_format
    add_file("hello.txt", "hello\n")
    committer = MiniGit::Committer.new(@repo, @store, @index, @refs)
    out, = capture_io { committer.commit("Initial commit") }
    assert_match(/\[main [0-9a-f]{7}\] Initial commit/, out)
  end
end
