require "test_helper"

# Signup, sign-in, clinic creation, join requests, approvals and role permissions.
class RolesAndClinicsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @clinic = Clinic.create!(name: "Central Vet", address: "Calle Mayor 1, Madrid")
    @other_clinic = Clinic.create!(name: "Other Vet", address: "Gran Vía 2, Madrid")

    @admin = professional("admin@clinic.test", :veterinarian, clinic: @clinic, admin: true)
    @vet = professional("vet@clinic.test", :veterinarian, clinic: @clinic)
    @staff = professional("staff@clinic.test", :staff, clinic: @clinic)
    @outsider = professional("outsider@clinic.test", :veterinarian, clinic: @other_clinic, admin: true)

    @owner = User.create!(email: "owner@example.test", password: "password")
    @pet = @owner.pets.create!(name: "Max", species: "dog", breed: "Labrador", birth_date: Date.new(2020, 1, 1),
                               weight: 10, sex: "male", neutered: false, vet: @vet)
    @booking_request = Appointment.create!(pet: @pet, vet: @vet, starts_at: 3.days.from_now.change(hour: 10),
                                   reason: "Check-up", status: :pending, initiated_by: :owner)
  end

  # ---------- sign-up ----------

  test "signup page offers pet owner and clinic professional" do
    get signup_path
    assert_response :success
    assert_match "Pet owner", response.body
    assert_match "Clinic professional", response.body

    get signup_path(type: "professional")
    assert_match "Veterinarian", response.body
    assert_match "Clinic staff", response.body
  end

  test "a clinic professional signs up with a role and lands on onboarding" do
    post vet_registration_path, params: { vet: { first_name: "Ana", last_name: "Gil", role: "staff",
                                                 email: "ana@clinic.test", password: "password",
                                                 password_confirmation: "password" } }
    ana = Vet.find_by!(email: "ana@clinic.test")
    assert ana.staff?
    assert_nil ana.clinic
    assert_redirected_to vets_onboarding_path
  end

  test "an unknown role is refused at sign-up" do
    assert_no_difference "Vet.count" do
      post vet_registration_path, params: { vet: { first_name: "Ana", last_name: "Gil", role: "admin",
                                                   email: "ana@clinic.test", password: "password",
                                                   password_confirmation: "password" } }
    end
  end

  test "a professional cannot change their own role" do
    sign_in @staff
    patch vet_registration_path, params: { vet: { role: "veterinarian", first_name: "New",
                                                  current_password: "password" } }
    assert @staff.reload.staff?
  end

  test "an email can only belong to one kind of account" do
    duplicate = Vet.new(email: @owner.email, password: "password", first_name: "A", last_name: "B")
    assert_not duplicate.valid?
  end

  # ---------- sign-in ----------

  test "one login page sends each account to its home" do
    post login_path, params: { login: { email: @owner.email, password: "password" } }
    assert_redirected_to root_path
    delete destroy_user_session_path

    post login_path, params: { login: { email: @staff.email, password: "password" } }
    assert_redirected_to vets_dashboard_path
  end

  test "a professional without a clinic is sent to onboarding" do
    newcomer = professional("new@clinic.test", :veterinarian)
    post login_path, params: { login: { email: newcomer.email, password: "password" } }
    assert_redirected_to vets_onboarding_path

    get vets_dashboard_path
    assert_redirected_to vets_onboarding_path
  end

  test "wrong password is refused" do
    post login_path, params: { login: { email: @owner.email, password: "nope" } }
    assert_response :unprocessable_entity
  end

  # ---------- clinic creation ----------

  test "a veterinarian creates a clinic and becomes its admin" do
    newcomer = professional("new@clinic.test", :veterinarian)
    sign_in newcomer

    assert_difference -> { Clinic.count } => 1, -> { ClinicMembership.count } => 1 do
      post vets_clinic_path, params: { clinic: { name: "New Clinic", address: "Calle Sol 3" } }
    end
    newcomer.reload
    assert_equal "New Clinic", newcomer.clinic.name
    assert newcomer.clinic_admin?
  end

  test "an invalid clinic creates nothing" do
    newcomer = professional("new@clinic.test", :veterinarian)
    sign_in newcomer
    assert_no_difference ["Clinic.count", "ClinicMembership.count"] do
      post vets_clinic_path, params: { clinic: { name: "", address: "" } }
    end
    assert_response :unprocessable_entity
  end

  test "staff cannot create a clinic" do
    newcomer = professional("newstaff@clinic.test", :staff)
    sign_in newcomer
    assert_no_difference "Clinic.count" do
      post vets_clinic_path, params: { clinic: { name: "Staff Clinic", address: "Calle Luna 4" } }
    end
  end

  # ---------- join requests and approvals ----------

  test "staff asks to join and an admin approves" do
    newcomer = professional("newstaff@clinic.test", :staff)
    sign_in newcomer
    post vets_clinic_memberships_path(clinic_id: @clinic.id)
    membership = newcomer.clinic_memberships.last
    assert membership.pending?

    sign_in @admin
    patch vets_clinic_membership_path(membership), params: { decision: "approve" }
    assert membership.reload.active?
    assert_equal @clinic, newcomer.reload.clinic
  end

  test "an admin can reject a request" do
    newcomer = professional("newstaff@clinic.test", :staff)
    membership = ClinicMembership.create!(vet: newcomer, clinic: @clinic, status: :pending)
    sign_in @admin
    patch vets_clinic_membership_path(membership), params: { decision: "reject" }
    assert membership.reload.rejected?
    assert_nil newcomer.reload.clinic
  end

  test "non-admins cannot approve requests" do
    newcomer = professional("newstaff@clinic.test", :staff)
    membership = ClinicMembership.create!(vet: newcomer, clinic: @clinic, status: :pending)

    [@vet, @staff].each do |member|
      sign_in member
      patch vets_clinic_membership_path(membership), params: { decision: "approve" }
      assert membership.reload.pending?
    end
  end

  test "an admin of another clinic cannot approve requests" do
    newcomer = professional("newstaff@clinic.test", :staff)
    membership = ClinicMembership.create!(vet: newcomer, clinic: @clinic, status: :pending)
    sign_in @outsider
    patch vets_clinic_membership_path(membership), params: { decision: "approve" }
    assert_response :not_found
    assert membership.reload.pending?
  end

  test "an invited professional accepts the invitation" do
    invitation = ClinicInvitation.create!(clinic: @clinic, invited_by: @admin, email: "invited@clinic.test")
    invited = professional("invited@clinic.test", :staff)
    sign_in invited
    patch accept_vets_invitation_path(invitation)
    assert_equal @clinic, invited.reload.clinic
    assert invitation.reload.accepted?
  end

  test "someone else cannot accept an invitation" do
    invitation = ClinicInvitation.create!(clinic: @clinic, invited_by: @admin, email: "invited@clinic.test")
    stranger = professional("stranger@clinic.test", :staff)
    sign_in stranger
    patch accept_vets_invitation_path(invitation)
    assert_nil stranger.reload.clinic
  end

  # ---------- permissions ----------

  test "staff see a patient read-only and cannot add medical records" do
    sign_in @staff
    get vets_pet_path(@pet)
    assert_response :success
    assert_match "Read-only", response.body

    get new_vets_pet_pet_file_path(@pet)
    assert_redirected_to vets_dashboard_path

    assert_no_difference "PetFile.count" do
      post vets_pet_pet_files_path(@pet), params: { pet_file: { title: "Notes", start_date: Date.current } }
    end
  end

  test "a veterinarian of the clinic adds a medical record" do
    sign_in @vet
    assert_difference "PetFile.count", 1 do
      post vets_pet_pet_files_path(@pet), params: { pet_file: { title: "Check-up", start_date: Date.current } }
    end
  end

  test "professionals of another clinic cannot see the patient" do
    sign_in @outsider
    get vets_pet_path(@pet)
    assert_response :not_found
  end

  test "staff can confirm a client's appointment request" do
    sign_in @staff
    patch vets_appointment_path(@booking_request), params: { appointment: { status: "confirmed" } }
    assert @booking_request.reload.confirmed?
  end

  test "staff cannot edit the clinic, an admin can" do
    sign_in @staff
    patch vets_clinic_path, params: { clinic: { name: "Renamed" } }
    assert_equal "Central Vet", @clinic.reload.name

    get vets_members_path
    assert_redirected_to vets_dashboard_path

    sign_in @admin
    patch vets_clinic_path, params: { clinic: { name: "Renamed" } }
    assert_equal "Renamed", @clinic.reload.name
  end

  test "a membership request cannot make someone admin" do
    newcomer = professional("newvet@clinic.test", :veterinarian)
    sign_in newcomer
    post vets_clinic_memberships_path(clinic_id: @clinic.id, admin: true, clinic_membership: { admin: true })
    assert_not newcomer.clinic_memberships.last.admin?
  end

  test "staff are not bookable by owners" do
    sign_in @owner
    get clinic_path(@clinic)
    assert_response :success
    assert_no_match @staff.last_name, response.body
  end

  test "pet owners cannot open the clinic portal" do
    sign_in @owner
    get vets_dashboard_path
    assert_redirected_to new_vet_session_path
  end

  private

  def professional(email, role, clinic: nil, admin: false)
    vet = Vet.create!(email: email, password: "password", role: role,
                      first_name: email.split("@").first.capitalize, last_name: "Test#{role.to_s.capitalize}#{email.hash.abs % 1000}",
                      clinic: clinic)
    ClinicMembership.create!(vet: vet, clinic: clinic, status: :active, admin: admin) if clinic
    vet
  end
end
