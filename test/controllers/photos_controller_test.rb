require "test_helper"

# Clinic covers and vet portraits: any signed-in account can see them, admins edit the clinic's.
class PhotosControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    @clinic.photo.attach(io: file_fixture("avatar.png").open, filename: "cover.png", content_type: "image/png")
    @admin = Vet.create!(email: "admin@clinic.test", password: "password", first_name: "Ana", last_name: "Gil",
                         role: :veterinarian, clinic: @clinic)
    ClinicMembership.create!(vet: @admin, clinic: @clinic, status: :active, admin: true)
    @vet = Vet.create!(email: "vet@clinic.test", password: "password", first_name: "Leo", last_name: "Paz",
                       role: :veterinarian, clinic: @clinic)
    ClinicMembership.create!(vet: @vet, clinic: @clinic, status: :active)
    @owner = User.create!(email: "owner@example.test", password: "password")
  end

  test "a signed-in owner sees the clinic photo" do
    sign_in @owner
    get clinic_photo_path(@clinic)
    assert_response :success
    assert_equal "image/png", response.media_type
  end

  test "photos need a signed-in account" do
    get clinic_photo_path(@clinic)
    assert_redirected_to new_user_session_path
  end

  test "a vet without photo answers 404" do
    sign_in @owner
    get vet_photo_path(@vet)
    assert_response :not_found
  end

  test "the clinic list shows the photo with a versioned URL" do
    sign_in @owner
    get clinics_path
    assert_select "img.clinic-card__photo[src=?]", clinic_photo_path(@clinic, v: @clinic.photo.blob_id, size: :cover)
  end

  test "?size= sends the light auto-cropped WebP version" do
    sign_in @owner
    get clinic_photo_path(@clinic, size: :thumb, v: @clinic.photo.blob_id)
    assert_response :success
    assert_equal "image/webp", response.media_type
    image = Vips::Image.new_from_buffer(response.body, "")
    assert_equal [300, 300], [image.width, image.height]
    assert_match "max-age=#{1.year.to_i}", response.headers["Cache-Control"]
  end

  test "an unknown size sends the original" do
    sign_in @owner
    get clinic_photo_path(@clinic, size: :huge)
    assert_equal "image/png", response.media_type
  end

  test "the original is sent when the cropped version can't be made" do
    # Not a real image: libvips fails on it, the page still gets the original file
    @clinic.photo.attach(io: file_fixture("notes.txt").open, filename: "broken.png", content_type: "image/png",
                         identify: false)
    sign_in @owner
    get clinic_photo_path(@clinic, size: :thumb)
    assert_response :success
    assert_equal "image/png", response.media_type
  end

  test "a clinic admin changes the clinic photo" do
    sign_in @admin
    patch vets_clinic_path, params: { clinic: { name: "Central Vet", address: "Calle Mayor 1, Madrid",
                                                photo: fixture_file_upload("avatar.png", "image/png") } }
    assert_redirected_to vets_members_path
    assert_equal "avatar.png", @clinic.reload.photo.filename.to_s
  end

  test "a vet who is not admin can't change it" do
    sign_in @vet
    patch vets_clinic_path, params: { clinic: { photo: fixture_file_upload("avatar.png", "image/png") } }
    assert_equal "cover.png", @clinic.reload.photo.filename.to_s
  end
end
