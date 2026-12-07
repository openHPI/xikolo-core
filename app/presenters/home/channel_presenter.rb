# frozen_string_literal: true

module Home
  class ChannelPresenter
    extend Forwardable
    include Rails.application.routes.url_helpers

    def_delegators :@channel,
      :code,
      :name

    def faqs
      @channel.faqs.order_by_id
    end

    def initialize(channel)
      @channel = channel
    end

    def logo_url
      @logo_url ||= Xikolo::S3.object(@channel.logo_uri).public_url if @channel.logo_uri?
    end

    def mobile_visual_url
      @mobile_visual_url ||= Xikolo::S3.object(@channel.mobile_visual_uri).public_url if @channel.mobile_visual_uri?
    end

    def stage_visual_url
      @stage_visual_url ||= Xikolo::S3.object(@channel.stage_visual_uri).public_url if @channel.stage_visual_uri?
    end

    def description
      Translations.new(@channel.description).to_s
    end

    def subtitle
      Translations.new(@channel.subtitle).to_s
    end

    def title
      Translations.new(@channel.title_translations).to_s
    end

    def meta_tags
      meta = {
        title: @channel.title,
        description: description&.truncate(150),
        og: {
          title: @channel.title,
          type: 'website',
          url: Xikolo.base_url.join(channel_path(@channel.code)),
          description: description&.truncate(150),
        },
      }

      meta[:og][:image] = stage_visual_url if stage_visual_url
      meta
    end

    def shorts
      signer = BunnySignedURL.new
      @shorts ||= @channel.shorts
        .active
        .with_video
        .merge(CourseService::Course.not_deleted)
        .map do |short|
          {
            id: short.id,
            thumbnail: signer.call(short.bunny_video_id)[:thumbnail],
          }
        end
    end

    def other_channels
      @other_channels ||= ::CourseService::Channel
        .where(public: true, affiliated: false, archived: false)
        .where.not(id: @channel.id)
        .order(Arel.sql('RANDOM()'))
        .limit(4)
    end
  end
end
