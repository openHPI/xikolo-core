# frozen_string_literal: true

class Admin::ChannelEditPresenter
  def initialize(form: nil, channel: nil)
    # The channel arrives from the API as a Restify resource (string-keyed,
    # supports `to_hash`). During the API consolidation it may also be a
    # CourseService::Channel AR record (which does not respond to
    # `to_hash`). Normalize to a string-keyed Hash so
    # `Admin::ChannelForm.from_resource` works for both.
    @channel = normalize_channel(channel)
    if form
      @form = form
    elsif channel.present?
      @form = Admin::ChannelForm.from_resource @channel
    else
      @form = Admin::ChannelForm.new
    end
  end

  def to_model
    @form
  end

  def logo_url
    @channel['logo_url']
  end

  def stage_visual_url
    @channel['stage_visual_url']
  end

  def mobile_visual_url
    @channel['mobile_visual_url']
  end

  private

  #
  # Turn a channel value of either shape into the string-keyed Hash that
  # +Admin::ChannelForm.from_resource+ and the URL readers above expect.
  # AR records have +to_hash+/+as_json+ undef'd
  # (CourseService::ApplicationRecord) and also lack the computed S3 URL
  # fields, so build the Hash from +attributes+ explicitly.
  #
  def normalize_channel(channel)
    return channel if channel.respond_to?(:to_hash)
    return {} if channel.nil?

    channel.attributes.transform_keys(&:to_s).merge(
      'logo_url' => channel.logo_url,
      'logo_upload_id' => channel.logo_id,
      'stage_visual_url' => channel.stage_visual_url,
      'stage_visual_upload_id' => channel.stage_visual_id,
      'mobile_visual_url' => channel.mobile_visual_url,
      'mobile_visual_upload_id' => channel.mobile_visual_id
    )
  end
end
