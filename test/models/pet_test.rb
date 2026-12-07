require "test_helper"

class PetTest < ActiveSupport::TestCase
  test "age_label counts a year on the birthday itself (same as the birthday banner)" do
    pet = Pet.new(birth_date: Date.current - 5.years)
    assert_equal "5 years", pet.age_label
    assert_equal 5, pet.age
  end

  test "age_label is in months for a pet under one year" do
    assert_equal "4 months", Pet.new(birth_date: Date.current - 125).age_label
  end
end
