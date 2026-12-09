require "test_helper"

# Writing in an existing chat with Paw
class MessagesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include FakePawHelper

  setup do
    @owner = User.create!(email: "owner@example.test", password: "password")
    @chat = @owner.chats.create!(title: "Paw")
    @chat.messages.create!(role: "user", content: "Hi")
    @chat.messages.create!(role: "assistant", content: "Hello!")
    sign_in @owner
  end

  test "the question is sent once, with the earlier messages as history" do
    with_fake_paw("Twice a day.") do |paw|
      post chat_messages_path(@chat), params: { message: { content: "How often should I feed him?" } }

      assert_redirected_to chat_path(@chat)
      assert_equal [%w[user Hi], %w[assistant Hello!]], paw.history
      assert_equal ["How often should I feed him?"], paw.asked
      assert_equal "Twice a day.", @chat.messages.last.content
    end
  end

  test "if Paw can't answer, the question is kept and the chat says to try again" do
    with_fake_paw(RubyLLM::Error.new("timeout")) do
      post chat_messages_path(@chat), params: { message: { content: "Still there?" } }
      follow_redirect!

      assert_equal "Still there?", @chat.messages.last.content
      assert_select ".paw-chat__alert", /try again/
    end
  end

  test "HTML typed in a message is not run" do
    @chat.messages.create!(role: "user", content: "<script>alert(1)</script> **hi**")
    get chat_path(@chat)

    assert_select ".paw-chat__msg script", 0
    assert_select ".paw-chat__msg strong", "hi"
  end

  test "can't write in someone else's chat" do
    other_chat = User.create!(email: "other@example.test", password: "password").chats.create!(title: "Paw")
    post chat_messages_path(other_chat), params: { message: { content: "Hi" } }
    assert_response :not_found
  end

  test "Paw gets the booking tools for this owner, and today's date" do
    with_fake_paw("Sure!") do |paw|
      post chat_messages_path(@chat), params: { message: { content: "Book a visit for Max" } }

      assert_equal %w[FindSlotsTool BookAppointmentTool], paw.tools.map { |tool| tool.class.name }
      assert(paw.tools.all? { |tool| tool.instance_variable_get(:@user) == @owner })
      assert_includes paw.instructions, "Now: #{I18n.l(Time.current, format: '%A %-d %B %Y')}"
      assert_includes paw.instructions, "book after I clearly say yes"
    end
  end

  test "without an OpenAI key, Paw says it isn't available instead of crashing" do
    with_fake_paw(RubyLLM::ConfigurationError.new("OpenAI provider is not configured")) do
      post chat_messages_path(@chat), params: { message: { content: "Hello?" } }
      follow_redirect!

      assert_response :success
      assert_select ".paw-chat__alert", /isn't available/
    end
  end
end
