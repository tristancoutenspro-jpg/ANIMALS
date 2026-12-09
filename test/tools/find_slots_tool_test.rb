require "test_helper"
require_relative "paw_tools_test_helper"

# Paw's find_slots tool, called directly (no LLM)
class FindSlotsToolTest < ActiveSupport::TestCase
  include PawToolsTestHelper

  setup do
    setup_owner_pet_and_vet
    @tool = FindSlotsTool.new(@owner)
  end

  test "uses the pet's family vet by default" do
    @max.update!(vet: @vet)
    result = @tool.call(pet_name: "max")

    assert_equal "Max", result[:pet]
    vet = result[:vets].sole
    assert_equal "Dr. Leo Paz", vet[:vet]
    assert_equal "Central Vet", vet[:clinic]
    assert_equal first_free_time.iso8601, vet[:free_times].first[:starts_at]
    assert_operator vet[:free_times].size, :<=, FindSlotsTool::MAX_SLOTS_PER_VET
  end

  test "without a family vet it asks for a clinic" do
    assert_match(/no family vet/, @tool.call(pet_name: "Max")[:error])
  end

  test "finds a clinic or a vet by name" do
    assert_equal ["Dr. Leo Paz"], @tool.call(pet_name: "Max", clinic_or_vet: "central")[:vets].pluck(:vet)
    assert_equal ["Dr. Leo Paz"], @tool.call(pet_name: "Max", clinic_or_vet: "Leo Paz")[:vets].pluck(:vet)
    assert_match(/No bookable vet/, @tool.call(pet_name: "Max", clinic_or_vet: "Nowhere")[:error])
  end

  test "starts from the day asked" do
    @max.update!(vet: @vet)
    day = Date.current + 5
    times = @tool.call(pet_name: "Max", from_date: day.iso8601)[:vets].first[:free_times]
    assert(times.all? { |slot| Time.zone.parse(slot[:starts_at]).to_date >= day })
  end

  test "only the owner's own pets" do
    other = User.create!(email: "other@example.test", password: "password")
    other.pets.create!(name: "Rex", species: "dog", birth_date: Date.new(2020, 1, 1), weight: 9, sex: "male", neutered: true)
    assert_match(/No pet named Rex/, @tool.call(pet_name: "Rex")[:error])
  end
end
