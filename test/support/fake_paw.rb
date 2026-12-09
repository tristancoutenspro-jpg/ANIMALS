# Stands in for RubyLLM in tests: records what Paw is sent and answers a fixed reply.
#   with_fake_paw("Hello!") { |paw| post ...; paw.asked }
class FakePaw
  Reply = Struct.new(:content)
  attr_reader :instructions, :history, :asked

  def initialize(reply)
    @reply = reply
    @history = []
    @asked = []
  end

  def with_instructions(text)
    @instructions = text
    self
  end

  # Paw's tools are tested on their own (test/tools): here they are only recorded
  attr_reader :tools

  def with_tools(*tools)
    @tools = tools
    self
  end

  def add_message(role:, content:)
    @history << [role.to_s, content]
  end

  def ask(content)
    @asked << content
    raise @reply if @reply.is_a?(Exception)

    Reply.new(@reply)
  end
end

module FakePawHelper
  def with_fake_paw(reply = "Paw's answer")
    paw = FakePaw.new(reply)
    original = Chat.llm
    Chat.llm = -> { paw }
    yield paw
  ensure
    Chat.llm = original
  end
end
