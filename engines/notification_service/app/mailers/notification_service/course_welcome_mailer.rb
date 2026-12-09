# frozen_string_literal: true

require 'hashie/mash'

module NotificationService
class CourseWelcomeMailer < ApplicationMailer # rubocop:disable Layout/IndentationWidth
  include NotificationService::MailerHelper

  layout 'notification_service/mailer'

  def welcome_mail(receiver, payload)
    I18n.with_locale get_language(receiver.language) do
      @payload = Hashie::Mash.new payload
      title = @payload.title
      subject = t('notification_service.course_welcome_mailer.welcome_mail.subject', course_title: title)
      header_label = t('notification_service.course_welcome_mailer.welcome_mail.mailheader_type')

      mail(to: receiver.email, subject:) do |format|
        format.text { render template: 'notification_service/course_welcome_mailer/welcome' }
        format.html do
          render template: 'mailers/course_welcome', layout: 'mailer',
            locals: {
              title:,
              subject:,
              header_label:,
              markdown: locale_string_from(@payload.text),
              show_notification_settings: true,
            }
        end
      end
    end
  end
end
end
