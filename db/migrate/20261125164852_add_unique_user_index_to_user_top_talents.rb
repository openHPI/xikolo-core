# frozen_string_literal: true

class AddUniqueUserIndexToUserTopTalents < ActiveRecord::Migration[8.1]
  def up
    # The table is empty, so these index changes can run in one transaction.
    safety_assured do
      remove_index :user_top_talents, :user_id, if_exists: true
      add_index :user_top_talents, :user_id, unique: true
      remove_index :user_top_talents, %i[user_id source]
    end
  end

  def down
    add_index :user_top_talents, %i[user_id source], unique: true
    remove_index :user_top_talents, :user_id
  end
end
