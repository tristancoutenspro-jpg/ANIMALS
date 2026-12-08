class MakePetOptionalOnChats < ActiveRecord::Migration[8.1]
  def change
    change_column_null :chats, :pet_id, true
  end
end
