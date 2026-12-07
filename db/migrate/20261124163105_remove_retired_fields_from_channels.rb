# frozen_string_literal: true

class RemoveRetiredFieldsFromChannels < ActiveRecord::Migration[8.1]
  def change
    safety_assured do
      remove_column :channels, :info_link, :jsonb, default: {}, null: false
      remove_column :channels, :stage_statement, :text
    end
  end
end
