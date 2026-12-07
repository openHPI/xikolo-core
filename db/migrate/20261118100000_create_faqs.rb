# frozen_string_literal: true

class CreateFaqs < ActiveRecord::Migration[8.1]
  def change
    create_table :faqs, id: :uuid, default: -> { 'uuid_generate_v7ms()' } do |t|
      t.uuid :channel_id
      t.jsonb :question_translations, default: {}
      t.jsonb :answer_translations, default: {}
      t.timestamps
    end

    add_index :faqs, :channel_id
  end
end
