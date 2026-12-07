# frozen_string_literal: true

class Faq < ApplicationRecord
  include Translatable

  translated_field :question, required: true
  translated_field :answer, required: true

  belongs_to :channel, class_name: 'CourseService::Channel', optional: true

  scope :order_by_id, -> { order(id: :asc) }

  scope :for_channel, ->(channel) { where(channel_id: channel.id) }
end
