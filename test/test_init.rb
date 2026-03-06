require "minitest/autorun"
require "tmpdir"
require "fileutils"

$LOAD_PATH.unshift(File.join(__dir__, "..", "lib"))
require "minigit/repository"

class TestInit < Minitest::Test
  def setup
    @tmpdir = Dir.mktmpdir
    @repo   = MiniGit::Repository.new(@tmpdir)
  end

  def teardown
    FileUtils.rm_rf(@tmpdir)
  end

  def test_creates_minigit_directory
    @repo.init
    assert File.directory?(File.join(@tmpdir, ".minigit"))
  end

  def test_creates_objects_directory
    @repo.init
    assert File.directory?(File.join(@tmpdir, ".minigit", "objects"))
  end

  def test_creates_refs_heads_directory
    @repo.init
    assert File.directory?(File.join(@tmpdir, ".minigit", "refs", "heads"))
  end

  def test_creates_head_file_with_correct_content
    @repo.init
    head = File.read(File.join(@tmpdir, ".minigit", "HEAD"))
    assert_equal "ref: refs/heads/main\n", head
  end

  def test_creates_index_file
    @repo.init
    assert File.exist?(File.join(@tmpdir, ".minigit", "index"))
  end

  def test_prints_initialized_message
    out, = capture_io { @repo.init }
    assert_match(/Initialized empty MiniGit repository/, out)
  end

  def test_warns_on_double_init
    @repo.init
    _, err = capture_io { @repo.init }
    assert_match(/warning: reinitialized/, err)
  end

  def test_initialized_predicate
    refute @repo.initialized?
    @repo.init
    assert @repo.initialized?
  end
end
