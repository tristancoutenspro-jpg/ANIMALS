class AddSystemPromptToPets < ActiveRecord::Migration[8.1]
  def change
    add_column :pets, :system_prompt, :text
  end
end
