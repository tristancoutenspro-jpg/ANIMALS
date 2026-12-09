require "test_helper"

# Paw (chatbot): the Paw button reopens the latest chat in the Paw sheet's frame,
# a new chat is only saved with its first message.
class ChatsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include FakePawHelper

  setup do
    @owner = User.create!(email: "owner@example.test", password: "password")
    @max = @owner.pets.create!(name: "Max", species: "dog", breed: "Labrador", birth_date: Date.new(2020, 1, 1),
                               weight: 10, sex: "male", neutered: false)
    sign_in @owner
  end

  test "every page has the Paw button and its sheet" do
    get pet_path(@max)
    assert_select ".paw-button[href=?][data-turbo-frame='paw_chat']", paw_path(pet_id: @max.id)
    assert_select "dialog#paw-chat turbo-frame#paw_chat"
  end

  test "the Paw button reopens the latest chat about that pet" do
    old = @owner.chats.create!(pet: @max, title: "Paw · Max")
    latest = @owner.chats.create!(pet: @max, title: "Paw · Max")
    latest.messages.create!(role: "user", content: "Is chocolate bad for dogs?")
    old.touch(time: 1.day.ago)

    get paw_path(pet_id: @max.id)
    assert_response :success
    assert_select "turbo-frame#paw_chat .paw-chat__msg--user", "Is chocolate bad for dogs?"
    assert_select "form.paw-chat__form[action=?]", chat_messages_path(latest)
  end

  test "with no chat yet (or ?new=1), a blank chat that isn't saved" do
    @owner.chats.create!(pet: @max, title: "Paw · Max")

    assert_no_difference "Chat.count" do
      get paw_path(pet_id: @max.id, new: 1)
    end
    assert_select ".paw-chat__msg--user", 0
    assert_select "form.paw-chat__form[action=?]", chats_path(pet_id: @max.id)
  end

  test "the first message creates the chat and Paw answers" do
    with_fake_paw("Yes, keep it away from Max.") do |paw|
      assert_difference "Chat.count", 1 do
        post chats_path(pet_id: @max.id), params: { message: { content: "Is chocolate bad?" } }
      end
      chat = Chat.last
      assert_redirected_to chat_path(chat)
      assert_equal [@max, "Paw · Max"], [chat.pet, chat.title]
      assert_equal [%w[user Is\ chocolate\ bad?], ["assistant", "Yes, keep it away from Max."]],
                   chat.messages.pluck(:role, :content)
      assert_includes paw.instructions, "Name: Max"
    end
  end

  test "an empty first message saves nothing" do
    assert_no_difference "Chat.count" do
      post chats_path, params: { message: { content: "  " } }
    end
    assert_response :unprocessable_entity
  end

  test "someone else's pet or chat can't be opened" do
    other = User.create!(email: "other@example.test", password: "password")
    other_chat = other.chats.create!(title: "Paw")

    get chat_path(other_chat)
    assert_response :not_found
    sign_in @owner # the 404 response doesn't keep the test sign-in
    rex = other.pets.create!(name: "Rex", species: "dog", breed: "Boxer", birth_date: Date.new(2021, 1, 1),
                             weight: 20, sex: "male", neutered: true)
    get paw_path(pet_id: rex.id)
    assert_response :not_found
  end
end
