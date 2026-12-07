require "test_helper"

class PhotoFocusTest < ActiveSupport::TestCase
  setup do
    @clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
  end

  test "finds the subject once and keeps it in the photo's metadata" do
    @clinic.photo.attach(io: file_fixture("avatar.png").open, filename: "cover.png", content_type: "image/png")
    focus = PhotoFocus.of(@clinic.photo)

    assert(focus.all? { |percent| percent.between?(0, 100) })
    assert_equal focus, @clinic.photo.blob.reload.metadata["focus"]
  end

  test "falls back to the center for an unreadable image" do
    @clinic.photo.attach(io: file_fixture("notes.txt").open, filename: "broken.png", content_type: "image/png",
                         identify: false)
    assert_equal [50, 50], PhotoFocus.of(@clinic.photo)
  end

  test "the center when there is no photo" do
    assert_equal [50, 50], PhotoFocus.of(@clinic.photo)
  end
end
