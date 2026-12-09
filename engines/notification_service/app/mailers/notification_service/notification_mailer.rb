# frozen_string_literal: true

require 'tracking_mail_interceptor'

module NotificationService
class NotificationMailer < ApplicationMailer # rubocop:disable Layout/IndentationWidth
  include NotificationService::MailerHelper

  layout :layout_name

  after_action :bulk_mail_headers
  after_action :unsubscribe_header
  after_action :track_links

  def notification(receiver, key, payload)
    @receiver = receiver

    I18n.with_locale get_language(@receiver.language) do
      @payload = Hashie::Mash.new payload
      @key = key

      @payload.mailheader_type = t("notification_service.notifications.#{key}.mailheader_type",
**payload.symbolize_keys, default: nil)
      @payload.mailheader_info = t("notification_service.notifications.#{key}.mailheader_info",
**payload.symbolize_keys, default: nil)

      subject = subject_for(key, payload)
      case key
        when 'news.announcement'
          newsletter(subject)
        when 'course.announcement', 'pinboard.new_post', 'pinboard.new_thread', 'pinboard.blocked_item'
          shared_notification(subject)
        else
          mail(to: @receiver.email, subject:, template_path: 'notification_service/notifications',
            template_name: key.tr('.', '/'))
      end
    end
  end

  private

  def newsletter(subject)
    mail(to: @receiver.email, subject:) do |format|
      format.text { render template: 'notification_service/notifications/news/announcement' }
      format.html do
        render template: 'mailers/newsletter', layout: 'mailer', locals: {
          title: locale_string_from(@payload.title),
          markdown: locale_string_from(@payload.text),
          label: @payload.mailheader_type,
          test: @payload.test?,
          header_label: 'open4All Newsletter',
          show_notification_settings: true,
          unsubscribe_announcement_url: @payload.disable_link_local,
          unsubscribe_all_url: @payload.disable_link_global,
        }
      end
    end
  end

  def shared_notification(subject)
    mail(to: @receiver.email, subject:) do |format|
      format.text { render template: "notification_service/notifications/#{@key.tr('.', '/')}" }
      format.html do
        template, body_locals = notification_view
        render template:, layout: 'mailer', locals: body_locals.merge(
          subject:,
          header_label: @payload.mailheader_type || subject,
          header_detail: @payload.mailheader_info,
          unsubscribe_announcement_url: @payload.disable_link_local,
          unsubscribe_all_url: @payload.disable_link_global,
          notification_settings: {
            translation_key: 'notification_service.application_mailer.disable_link',
            email: @receiver.email,
            type_key: "notifications.type.#{@key}",
          }
        )
      end
    end
  end

  def notification_view
    translation_key = "notification_service.notifications.#{@key}"
    case @key
      when 'course.announcement'
        ['mailers/announcement', {
          title: locale_string_from(@payload.title),
          markdown: locale_string_from(@payload.text),
          markdown_renderer: MarkdownService,
          test_notice: (@payload.test? ? t("#{translation_key}.test_notice") : nil),
        }]
      when 'pinboard.blocked_item'
        ['mailers/forum_blocked_item', {item_url: @payload.item_url}]
      else
        ['mailers/forum_activity', {
          payload: @payload,
          translation_key:,
          show_reply_hint: @key == 'pinboard.new_post' && @payload.topic_author_id == @receiver.id,
        }]
    end
  end

  def layout_name
    @key == 'pinboard.blocked_item' ? 'notification_service/old' : 'notification_service/mailer'
  end

  # For the following notification types, we let mailboxes know that we are
  # sending emails in bulk, to prevent them from sending back out-of-office
  # emails and similar automatically generated responses.
  BULK_MAIL_TYPES = ['news.announcement'].freeze
  private_constant :BULK_MAIL_TYPES

  def bulk_mail_headers
    return unless BULK_MAIL_TYPES.include? @key

    headers['Precedence'] = 'bulk'
    headers['Auto-Submitted'] = 'auto-generated'
  end

  # If we are provided a URL where this type of notification's (or all emails)
  # can be unsubscribed, add this URL to the appropriate mail headers so that
  # compliant mail clients can offer one-click unsubscription.
  def unsubscribe_header
    return unless disable_link

    headers['List-Unsubscribe'] = "<#{disable_link}>"
  end

  # Rewrite URLs so that we can track email views and clicks on links.
  def track_links
    return unless Xikolo.config.track_mails

    # HACK: Call the old interceptor which takes care of rewriting here. In the
    # short-term future, this will be rewritten to a properly testable class.
    #
    # This will be used to rewrite the payload content, instead of reaching
    # into the depths of the assembled mail message object (@_message is
    # a private ActionMailer variable, it should not be touched).
    TrackingMailInterceptor.delivering_email(
      @_message,
      {
        'tracking_user' => UUID4(@receiver.id).to_str(format: :base62),
        'tracking_type' => @payload['tracking_type'],
        'tracking_campaign' => @payload['tracking_campaign'],
        'tracking_id' => @payload['tracking_id'] && UUID4(@payload['tracking_id']).to_str(format: :base62),
        'tracking_course_id' => @payload['tracking_course_id'],
      }.compact
    )
  end

  def disable_link
    @payload.disable_link_local || @payload.disable_link_global
  end

  def subject_for(key, payload)
    if payload.key?('subject') || payload.key?(:subject)
      subject = payload['subject'] || payload[:subject]
      if subject.is_a?(Hash)
        locale_string_from subject
      else
        subject.to_s
      end
    else
      # title can be a multilingual hash
      I18n.t("notification_service.notifications.#{key}.subject", **payload.symbolize_keys)
    end
  end
end
end
