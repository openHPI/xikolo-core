# frozen_string_literal: true

class TopTalent < ApplicationRecord
  self.table_name = :user_top_talents
  self.ignored_columns += %w[revoked_at]

  has_paper_trail on: [:destroy]

  belongs_to :user, class_name: 'AccountService::User', inverse_of: :top_talent

  enum :source, {
    admin: 'admin',
    course: 'course',
  }, prefix: :source
end
