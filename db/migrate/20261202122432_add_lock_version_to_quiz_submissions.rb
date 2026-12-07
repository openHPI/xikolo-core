# frozen_string_literal: true

class AddLockVersionToQuizSubmissions < ActiveRecord::Migration[8.1]
  def change
    add_column :quiz_submissions, :lock_version, :integer, default: 0, null: false
  end
end
