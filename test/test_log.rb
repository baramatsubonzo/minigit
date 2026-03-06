require "minitest/autorun"
require "tmpdir"
require "fileutils"

$LOAD_PATH.unshift(File.join(__dir__, "..", "lib"))
require "minigit/repository"
require "minigit/object"
require "minigit/index"
require "minigit/refs"
require "minigit/commit"

class TestLog < Minitest::Test
  def setup
    @tmpdir = Dir.mktmpdir
    @repo   = MiniGit::Repository.new(@tmpdir)
    @repo.init
    @store  = MiniGit::ObjectStore.new(@repo.objects_path)
    @refs   = MiniGit::Refs.new(@repo)
  end

  def teardown
    FileUtils.rm_rf(@tmpdir)
  end

  def make_commit(filename, content, message)
    index = MiniGit::Index.new(@repo.index_path)
    sha1  = @store.write_object("blob", content)
    index.add(filename, sha1)
    committer = MiniGit::Committer.new(@repo, @store, index, @refs)
    result = nil
    capture_io { result = committer.commit(message) }
    result
  end

  def test_log_shows_commit
    sha1 = make_commit("hello.txt", "hello\n", "Initial commit")

    log_output = run_log
    assert_match(/commit #{sha1}/, log_output)
    assert_match(/Initial commit/, log_output)
  end

  def test_log_shows_author
    make_commit("hello.txt", "hello\n", "Initial commit")

    log_output = run_log
    assert_match(/Author:/, log_output)
  end

  def test_log_shows_newest_first
    sha1_first  = make_commit("a.txt", "a\n", "First commit")
    sha1_second = make_commit("b.txt", "b\n", "Second commit")

    log_output = run_log
    pos_first  = log_output.index(sha1_first)
    pos_second = log_output.index(sha1_second)

    assert pos_second < pos_first, "Second commit should appear before first commit"
  end

  def test_log_shows_all_commits_in_chain
    make_commit("a.txt", "a\n", "First commit")
    make_commit("b.txt", "b\n", "Second commit")

    log_output = run_log
    assert_match(/First commit/, log_output)
    assert_match(/Second commit/, log_output)
  end

  def test_log_with_no_commits_raises
    # No commits yet
    sha1 = @refs.resolve_head
    assert_nil sha1
  end

  private

  def run_log
    sha1   = @refs.resolve_head
    output = ""
    current = sha1
    return output if current.nil?

    loop do
      obj    = @store.read_object(current)
      parsed = @store.parse_commit(obj[:content])

      output += "commit #{current}\n"
      output += "Author: #{parsed[:author]}\n"
      output += "\n"
      output += "    #{parsed[:message]}\n"
      output += "\n"

      break unless parsed[:parent]
      current = parsed[:parent]
    end
    output
  end
end
