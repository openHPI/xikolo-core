# frozen_string_literal: true

class Admin::ChannelForm < XUI::Form
  extend ChannelHelper

  self.form_name = 'channel'

  # Build a form from a channel record (used by from_resource)
  def self.from_resource(channel)
    form = super

    translations = channel['title_translations'] || {}

    form.title_en = translations['en']
    form.title_de = translations['de']

    form
  end

  attribute :id, :uuid
  attribute :code, :single_line_string
  attribute :title_en, :string
  attribute :title_de, :string
  attribute :public, :boolean
  attribute :logo_upload_id, :upload,
    purpose: :course_channel_logo,
    size: 0..(2.megabytes)
  attribute :mobile_visual_upload_id, :upload,
    purpose: :course_channel_mobile_visual,
    image_width: mobile_min_width,
    image_height: mobile_min_height
  attribute :stage_visual_upload_id, :upload,
    purpose: :course_channel_stage_visual,
    image_width: stage_min_width,
    image_height: stage_min_height

  localized_attribute :subtitle, :single_line_string
  localized_attribute :description, :markup

  validates :code, presence: true

  def to_param
    code
  end

  def to_resource
    resource = super
    resource.merge('title_translations' => {'de' => resource['title_de'], 'en' => resource['title_en']})
  end
end
